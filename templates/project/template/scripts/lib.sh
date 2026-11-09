#!/usr/bin/env bash
# Shared helpers for ops scripts. Source, don't execute.
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_ROOT"

if [[ -f .env ]]; then
  set -a
  # shellcheck disable=SC1091
  source .env
  set +a
fi

DEPLOY_DIR="$PROJECT_ROOT/.deploy"
METRICS_DIR="$PROJECT_ROOT/.metrics"
mkdir -p "$DEPLOY_DIR" "$METRICS_DIR"

if [[ -f "$DEPLOY_DIR/current_tag" ]]; then
  APP_TAG="${APP_TAG_OVERRIDE:-$(cat "$DEPLOY_DIR/current_tag")}"
fi
export APP_TAG="${APP_TAG:-local}"

dc() { docker compose -f compose.yml "$@"; }

log() { printf '%s [%s] %s\n' "$(date -Iseconds)" "$(basename "$0")" "$*"; }

# write_metric <file-stem> <metric lines...>  — atomic write for node-exporter textfile collector
write_metric() {
  local stem="$1"; shift
  local tmp="$METRICS_DIR/.${stem}.prom.$$"
  printf '%s\n' "$@" > "$tmp"
  mv "$tmp" "$METRICS_DIR/${stem}.prom"
}
