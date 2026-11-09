#!/usr/bin/env bash
# Automated restore test (stage 10): restore the latest dump into a throwaway Postgres
# container and run sanity checks. Never touches the production database.
# Cron example (weekly, Sunday 03:30):
#   30 3 * * 0 cd /opt/<project> && scripts/restore-test.sh >> /var/log/<project>-restore-test.log 2>&1
source "$(dirname "$0")/lib.sh"

BACKUP_DIR="${BACKUP_DIR:-./backups}"
DUMP="${1:-$(ls -1t "$BACKUP_DIR"/app-*.dump 2>/dev/null | head -n1 || true)}"
CONTAINER="restore-test-$$"
PG_IMAGE="postgres:16.4"

report() {
  write_metric restore_test \
    "restore_test_last_run_timestamp_seconds $(date +%s)" \
    "restore_test_success $1"
}
cleanup() { docker rm -f "$CONTAINER" >/dev/null 2>&1 || true; }
trap cleanup EXIT
trap 'log "RESTORE TEST FAILED (line $LINENO)"; report 0; exit 1' ERR

[[ -n "$DUMP" && -f "$DUMP" ]] || { log "no dump found in $BACKUP_DIR"; report 0; exit 1; }
log "testing restore of $DUMP"

docker run -d --name "$CONTAINER" -e POSTGRES_PASSWORD=restoretest -e POSTGRES_DB=restoretest \
  "$PG_IMAGE" >/dev/null
for _ in $(seq 1 30); do
  docker exec "$CONTAINER" pg_isready -U postgres -d restoretest >/dev/null 2>&1 && break
  sleep 2
done

docker cp "$DUMP" "$CONTAINER:/tmp/restore.dump"
docker exec "$CONTAINER" pg_restore -U postgres -d restoretest --no-owner --exit-on-error /tmp/restore.dump

q() { docker exec "$CONTAINER" psql -U postgres -d restoretest -tAc "$1"; }

TABLES="$(q "SELECT count(*) FROM information_schema.tables WHERE table_schema='public'")"
MIGRATIONS="$(q "SELECT count(*) FROM django_migrations")"
log "restored: $TABLES tables, $MIGRATIONS migrations applied"
(( TABLES > 0 && MIGRATIONS > 0 )) || { log "sanity check failed"; report 0; exit 1; }

# Project-specific checks go here, e.g. latest record is recent:
# LATEST="$(q "SELECT extract(epoch FROM max(created_at))::bigint FROM samples_sample")"
# (( $(date +%s) - LATEST < 3*86400 )) || { log "data looks stale"; report 0; exit 1; }

report 1
log "restore test passed"
