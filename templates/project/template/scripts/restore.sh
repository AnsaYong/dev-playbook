#!/usr/bin/env bash
# Restore the app database from a dump. DESTRUCTIVE: replaces the current database.
# Usage: scripts/restore.sh backups/app-YYYYmmdd-HHMMSS.dump
source "$(dirname "$0")/lib.sh"

DUMP="${1:?usage: scripts/restore.sh <dumpfile>}"
[[ -f "$DUMP" ]] || { log "no such file: $DUMP"; exit 1; }

read -r -p "This REPLACES database '$POSTGRES_DB' with $DUMP. Type the database name to continue: " ok
[[ "$ok" == "$POSTGRES_DB" ]] || { log "aborted"; exit 1; }

log "stopping app"
dc stop backend nginx || true

log "restoring $DUMP"
dc exec -T db pg_restore -U "$POSTGRES_USER" -d "$POSTGRES_DB" --clean --if-exists --no-owner \
  --exit-on-error < "$DUMP"

log "starting app"
dc up -d
log "restore complete — verify /health/ready and run the smoke test"
