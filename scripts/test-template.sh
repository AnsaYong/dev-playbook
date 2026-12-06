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
REGISTRY_PORT="${REGISTRY_PORT:-15055}"

step() { printf '\n=== [%s] %s\n' "$NAME" "$*"; }

cleanup() {
  status=$?
  docker rm -f "$NAME-registry" >/dev/null 2>&1 || true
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
# An ignored template file exists on this disk but not in a clone, so passing here proves nothing.
IGNORED="$(git -C "$ROOT" ls-files --others --ignored --exclude-standard -- templates \
  | grep -vE '(__pycache__|\.DS_Store|\.ruff_cache|\.pytest_cache)' || true)"
if [[ -n "$IGNORED" ]]; then
  printf 'template files ignored by git:\n%s\n' "$IGNORED" >&2
  exit 1
fi
# --vcs-ref=HEAD plus a dirty tree means copier renders what is on disk now.
copier copy --trust --defaults --quiet --vcs-ref=HEAD \
  -d project_name="$NAME" -d project_slug="$(echo "$NAME" | tr '[:upper:]' '[:lower:]')" \
  -d backend_framework="$FRAMEWORK" -d multi_tenant="$MT" -d use_keycloak="$KC" \
  "$ROOT/templates/project" "$APP"
cd "$APP"
for f in docs/BRIEF.md docs/ACCESS.md docs/RISKS.md docs/DEPENDENCIES.md docs/READINESS.md cliff.toml \
  frontend/package-lock.json frontend/eslint.config.js; do
  [[ -s "$f" ]] || { echo "missing from the generated project: $f" >&2; exit 1; }
done
! grep -n '{{\|{%' docs/*.md || { echo "unrendered template tags in docs" >&2; exit 1; }
sed -e 's/CHANGE_ME[^ ]*/ci-only-not-a-secret-0123456789abcdefghij/' \
    -e "s/^HTTP_PORT=.*/HTTP_PORT=$HTTP_PORT/" \
    -e "s#^REGISTRY=.*#REGISTRY=localhost:$REGISTRY_PORT/pbtest#" .env.example > .env
set -a; # shellcheck disable=SC1091
source .env; set +a
unset APP_TAG # deploy.sh decides the tag, as on a server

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
# Through make, as a developer runs them (on Linux this also proves file permissions).
make lint
make test
dcdev down -v >/dev/null 2>&1

step "dev stack: frontend installs from the lockfile, nothing is root-owned, uploads can be written"
dcdev up -d frontend
curl -fsS --retry 120 --retry-delay 5 --retry-all-errors -o /dev/null http://localhost:5173/
[[ -z "$(find frontend backend -user root -not -path '*/node_modules/*' 2>/dev/null | head -1)" ]] \
  || { echo "root-owned files in the project:" >&2; find frontend backend -user root >&2; exit 1; }
dcdev run --rm --no-deps backend sh -c 'mkdir -p "$MEDIA_ROOT" && touch "$MEDIA_ROOT/probe"'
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

if [[ -n "${E2E:-}" ]]; then
  step "browser smoke test (Playwright)"
  make e2e
fi

step "metrics exporter connects with a statistics-only role"
dc --profile monitoring up -d postgres-exporter
dc exec -T backend curl -fsS --retry 30 --retry-delay 2 --retry-all-errors -o /dev/null \
  http://postgres-exporter:9187/metrics
dc exec -T backend curl -fsS http://postgres-exporter:9187/metrics | grep -x "pg_up 1"
[[ "$(admin_sql "SELECT rolsuper OR rolbypassrls FROM pg_roles WHERE rolname = 'monitor'")" == "f" ]]
dc --profile monitoring rm -sf postgres-exporter >/dev/null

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
[[ "$(admin_sql "SELECT has_table_privilege('monitor', 'probe', 'SELECT')")" == "f" ]]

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

step "deploy: first release on an empty server"
dc down -v >/dev/null 2>&1
docker run -d --name "$NAME-registry" -p "127.0.0.1:$REGISTRY_PORT:5000" registry:2 >/dev/null
release() { APP_TAG="$1" dc build --quiet backend nginx; APP_TAG="$1" dc push --quiet backend nginx; }
running_tag() { docker inspect --format '{{.Config.Image}}' "$(dc ps -q backend)" | sed 's/.*://'; }
expect_live() { # expect_live <tag>
  [[ "$(running_tag)" == "$1" ]]
  [[ "$(cat .deploy/current_tag)" == "$1" ]]
  curl -fsS "http://localhost:$HTTP_PORT/health/ready" >/dev/null
}
release v1.0.0
scripts/deploy.sh v1.0.0
expect_live v1.0.0

step "deploy: a release that adds a migration"
if [[ "$FRAMEWORK" == "django" ]]; then
  mkdir -p backend/core/migrations
  touch backend/core/migrations/__init__.py
  cat > backend/core/migrations/0001_release_marker.py <<'EOF'
from django.db import migrations


class Migration(migrations.Migration):
    dependencies = []
    operations = [migrations.RunSQL("CREATE TABLE release_marker (id int)")]
EOF
  ENTRYPOINT_FILE=backend/config/wsgi.py
else
  cat > backend/migrations/versions/0002_release_marker.py <<'EOF'
from alembic import op

revision = "0002"
down_revision = "0001"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.execute("CREATE TABLE release_marker (id int)")
EOF
  ENTRYPOINT_FILE=backend/app/main.py
fi
release v1.1.0
scripts/deploy.sh v1.1.0
expect_live v1.1.0
[[ "$(cat .deploy/previous_tag)" == "v1.0.0" ]]
[[ "$(admin_sql "SELECT tableowner FROM pg_tables WHERE tablename = 'release_marker'")" == "migrator" ]]

step "rollback to the previous release, database already migrated"
scripts/deploy.sh --rollback
expect_live v1.0.0

step "deploy: a release that crashes is rolled back automatically"
echo 'raise RuntimeError("broken release")' >> "$ENTRYPOINT_FILE"
release v1.2.0
started=$SECONDS
if scripts/deploy.sh v1.2.0; then
  echo "deploy of a broken release reported success" >&2
  exit 1
fi
expect_live v1.0.0
echo "rolled back in $((SECONDS - started)) s"
(( SECONDS - started < 240 )) || { echo "rollback took too long" >&2; exit 1; }

step "make targets use the deployed tag, not the one in .env"
[[ "$(printf 'print-tag:\n\t@echo $$APP_TAG\n' | make -s -f Makefile -f - print-tag)" == "v1.0.0" ]]

step "PASSED"
