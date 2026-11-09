#!/usr/bin/env bash
# Pull-based deploy with automatic rollback (stage 06).
# Usage: scripts/deploy.sh v1.4.0     |   scripts/deploy.sh --rollback
source "$(dirname "$0")/lib.sh"

HEALTH_URL="http://127.0.0.1:${HTTP_PORT:-8080}/health/ready"
CURRENT="$(cat "$DEPLOY_DIR/current_tag" 2>/dev/null || echo none)"

if [[ "${1:-}" == "--rollback" ]]; then
  TARGET="$(cat "$DEPLOY_DIR/previous_tag" 2>/dev/null || true)"
  [[ -n "$TARGET" ]] || { log "no previous tag recorded"; exit 1; }
  SKIP_BACKUP=1
else
  TARGET="${1:?usage: scripts/deploy.sh <tag> | --rollback}"
fi

wait_healthy() {
  for _ in $(seq 1 30); do
    curl -fsS "$HEALTH_URL" >/dev/null 2>&1 && return 0
    sleep 4
  done
  return 1
}

start_tag() {
  export APP_TAG="$1"
  dc pull backend nginx
  dc up -d --remove-orphans
}

log "deploying $TARGET (current: $CURRENT)"

if [[ -z "${SKIP_BACKUP:-}" ]]; then
  log "pre-deploy backup"
  "$(dirname "$0")/backup.sh"
fi

export APP_TAG="$TARGET"
dc pull backend nginx
log "running migrations"
dc run --rm backend python manage.py migrate --noinput
start_tag "$TARGET"

if wait_healthy; then
  [[ "$CURRENT" != "none" && "$CURRENT" != "$TARGET" ]] && echo "$CURRENT" > "$DEPLOY_DIR/previous_tag"
  echo "$TARGET" > "$DEPLOY_DIR/current_tag"
  echo "$(date -Iseconds) deployed $TARGET (from $CURRENT)" >> "$DEPLOY_DIR/history.log"
  log "deploy OK: $TARGET"
else
  log "health check FAILED for $TARGET — rolling back to $CURRENT"
  if [[ "$CURRENT" != "none" ]]; then
    start_tag "$CURRENT"
    wait_healthy && log "rollback OK" || log "ROLLBACK ALSO UNHEALTHY — manual intervention needed"
  fi
  echo "$(date -Iseconds) FAILED $TARGET, rolled back to $CURRENT" >> "$DEPLOY_DIR/history.log"
  log "note: migrations are not reversed automatically — they must be backward compatible"
  exit 1
fi
