#!/usr/bin/env bash
# Database roles (stage 08, ADR-0002). Idempotent: safe to run again at any time.
#
#   app role   : what the running application uses. No superuser, no BYPASSRLS, no DDL.
#   migrator   : owns the schema and runs migrations. BYPASSRLS so data migrations see all rows.
#   backup     : read-only, BYPASSRLS so dumps are complete. No password (container socket only).
#   monitor    : statistics only (pg_monitor), for the Prometheus postgres exporter.
#
# Runs automatically when the database volume is first created, and on demand with
# `make db-roles` (for example after a restore).
# The superuser (POSTGRES_USER inside this container) is for setup only.
set -euo pipefail

: "${APP_DB_USER:?}" "${APP_DB_PASSWORD:?}" "${DB_MIGRATOR_PASSWORD:?}" "${DB_MONITOR_PASSWORD:?}"

if [[ "$APP_DB_USER" == "$POSTGRES_USER" ]]; then
  echo "ERROR: the app role ($APP_DB_USER) must not be the database superuser." >&2
  echo "Set POSTGRES_USER and DB_ADMIN_USER to different names in .env." >&2
  exit 1
fi

psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" \
  -v app="$APP_DB_USER" -v app_pw="$APP_DB_PASSWORD" -v mig_pw="$DB_MIGRATOR_PASSWORD" \
  -v mon_pw="$DB_MONITOR_PASSWORD" <<'SQL'
SELECT format('CREATE ROLE %I', name)
FROM (VALUES (:'app'), ('migrator'), ('backup'), ('monitor')) AS wanted(name)
WHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname = wanted.name) \gexec

ALTER ROLE :"app" LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOBYPASSRLS PASSWORD :'app_pw';
ALTER ROLE migrator LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE BYPASSRLS PASSWORD :'mig_pw';
ALTER ROLE backup LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE BYPASSRLS;
GRANT pg_read_all_data TO backup;
ALTER ROLE monitor LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOBYPASSRLS PASSWORD :'mon_pw';
GRANT pg_monitor TO monitor;

GRANT USAGE, CREATE ON SCHEMA public TO migrator;
GRANT USAGE ON SCHEMA public TO :"app";

-- Hand objects owned by anyone else to the migrator (restored dumps, hand-made tables).
SELECT format('ALTER %s public.%I OWNER TO migrator',
              CASE c.relkind WHEN 'v' THEN 'VIEW' WHEN 'm' THEN 'MATERIALIZED VIEW'
                             WHEN 'S' THEN 'SEQUENCE' ELSE 'TABLE' END,
              c.relname)
FROM pg_class c
WHERE c.relnamespace = 'public'::regnamespace
  AND c.relkind IN ('r', 'p', 'v', 'm', 'S')
  AND c.relowner <> 'migrator'::regrole
  -- sequences owned by a column follow their table; extension objects stay put
  AND NOT EXISTS (SELECT FROM pg_depend d WHERE d.objid = c.oid
                  AND (d.deptype = 'e' OR (c.relkind = 'S' AND d.deptype IN ('a', 'i'))))
ORDER BY (c.relkind = 'S') \gexec

SELECT format('ALTER TYPE public.%I OWNER TO migrator', t.typname)
FROM pg_type t
WHERE t.typnamespace = 'public'::regnamespace AND t.typtype = 'e'
  AND t.typowner <> 'migrator'::regrole \gexec

GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO :"app";
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO :"app";
ALTER DEFAULT PRIVILEGES FOR ROLE migrator IN SCHEMA public
  GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO :"app";
ALTER DEFAULT PRIVILEGES FOR ROLE migrator IN SCHEMA public
  GRANT USAGE, SELECT ON SEQUENCES TO :"app";
SQL
echo "database roles ready"
