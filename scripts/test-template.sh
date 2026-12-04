#!/usr/bin/env bash
# Prove one template variant works end to end (roadmap phase 1). Needs Docker, Compose, copier.
# Usage: scripts/test-template.sh <django|fastapi> <multi_tenant: true|false> <keycloak: true|false>
# Set KEEP=1 to leave the stack and the rendered project behind for debugging.
set -euo pipefail

FRAMEWORK="${1:?framework}"; MT="${2:?multi_tenant}"; KC="${3:?use_keycloak}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NAME="pbtest-$FRAMEWORK-mt$MT-kc$KC"
WORK="$(mktemp -d)"
APP="$WORK/$NAME"
export HTTP_PORT="${HTTP_PORT:-18080}"

step() { printf '\n=== [%s] %s\n' "$NAME" "$*"; }

cleanup() {
  status=$?
  if [[ -d "$APP" ]]; then
    cd "$APP"
    if (( status != 0 )); then
      docker compose -f compose.yml logs --tail=60 || true
    fi
    if [[ -z "${KEEP:-}" ]]; then
      # Not compose.dev.yml here: it moves nginx behind a profile, so `down` would leave it running.
      docker compose -f compose.yml --profile tools --profile monitoring down -v --remove-orphans \
        >/dev/null 2>&1 || true
      rm -rf "$WORK"
    else
      echo "kept: $APP"
    fi
  fi
  exit $status
}
trap cleanup EXIT

step "render"
# --vcs-ref=HEAD plus a dirty tree means copier renders what is on disk now.
copier copy --trust --defaults --quiet --vcs-ref=HEAD \
  -d project_name="$NAME" -d project_slug="$(echo "$NAME" | tr '[:upper:]' '[:lower:]')" \
  -d backend_framework="$FRAMEWORK" -d multi_tenant="$MT" -d use_keycloak="$KC" \
  "$ROOT/templates/project" "$APP"
cd "$APP"
sed -e 's/CHANGE_ME[^ ]*/ci-only-not-a-secret-0123456789abcdefghij/' \
    -e "s/^HTTP_PORT=.*/HTTP_PORT=$HTTP_PORT/" .env.example > .env
set -a; # shellcheck disable=SC1091
source .env; set +a

dc() { docker compose -f compose.yml "$@"; }
dcdev() { docker compose -f compose.yml -f compose.dev.yml "$@"; }
admin_sql() { dc exec -T db psql -v ON_ERROR_STOP=1 -U "$DB_ADMIN_USER" -d "$POSTGRES_DB" -tAc "$1"; }
# Connects over TCP with the app's password, exactly as the application does.
app_sql() {
  dc exec -T -e PGPASSWORD="$POSTGRES_PASSWORD" db \
    psql -v ON_ERROR_STOP=1 -h db -U "$POSTGRES_USER" -d "$POSTGRES_DB" -tAc "$1"
}

step "lint and tests (dev image, PostgreSQL 16)"
dcdev build --quiet test
dcdev run --rm --no-deps test ruff check .
dcdev run --rm --no-deps test ruff format --check .
dcdev run --rm test
dcdev down -v >/dev/null 2>&1

step "boot the production-like stack"
dc build --quiet backend nginx
dc up -d --wait db
dc run --rm migrate
dc up -d --wait backend nginx
curl -fsS "http://localhost:$HTTP_PORT/health/ready"; echo

if [[ "$KC" == "true" ]]; then
  step "Keycloak answers through Nginx (first start can take a few minutes)"
  curl -fsS --retry 120 --retry-delay 5 --retry-all-errors -o /dev/null \
    "http://localhost:$HTTP_PORT/auth/realms/master"
fi

step "app role cannot bypass row-level security"
[[ "$(app_sql "SELECT rolsuper OR rolbypassrls FROM pg_roles WHERE rolname = current_user")" == "f" ]]
! app_sql "CREATE TABLE should_not_exist (id int)" 2>/dev/null

step "cross-tenant isolation on the booted stack"
# Created by the migrator, exactly as a real migration would.
dc exec -T db psql -v ON_ERROR_STOP=1 -U "$DB_ADMIN_USER" -d "$POSTGRES_DB" <<'SQL'
SET ROLE migrator;
CREATE TABLE probe (id serial PRIMARY KEY, tenant_id bigint NOT NULL, v text);
INSERT INTO probe (tenant_id, v) VALUES (1, 'a'), (2, 'b');
ALTER TABLE probe ENABLE ROW LEVEL SECURITY;
ALTER TABLE probe FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON probe
  USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::bigint);
SQL
[[ "$(app_sql "SELECT count(*) FROM probe")" == "0" ]]
[[ "$(app_sql "SET app.tenant_id = '1'; SELECT string_agg(v, ',') FROM probe" | tail -1)" == "a" ]]

step "backup and restore test"
scripts/backup.sh
scripts/restore-test.sh

step "restore into the live database"
admin_sql "DELETE FROM probe" >/dev/null
echo "$POSTGRES_DB" | scripts/restore.sh "$(ls -1t backups/app-*.dump | head -n1)"
dc up -d --wait backend nginx
[[ "$(admin_sql "SELECT count(*) FROM probe")" == "2" ]]
[[ "$(app_sql "SELECT count(*) FROM probe")" == "0" ]]   # isolation survived the restore
curl -fsS "http://localhost:$HTTP_PORT/health/ready" >/dev/null

step "db-roles hands superuser-owned objects to the migrator"
admin_sql "CREATE TABLE stray (id serial PRIMARY KEY)" >/dev/null
dc exec -T db bash /docker-entrypoint-initdb.d/10-roles.sh >/dev/null
[[ "$(admin_sql "SELECT tableowner FROM pg_tables WHERE tablename = 'stray'")" == "migrator" ]]
app_sql "INSERT INTO stray DEFAULT VALUES" >/dev/null

step "PASSED"
