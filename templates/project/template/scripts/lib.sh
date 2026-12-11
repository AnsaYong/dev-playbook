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

# redact: filter that hides secrets in text that is about to be kept or shared (diagnose.sh).
# Hides the value after password/secret/token/key/authorization names and the password in
# connection URLs. It is a safety net, not a guarantee: read a report before sending it on.
redact() {
  sed -E \
    -e 's/([Pp][Aa][Ss][Ss][A-Za-z_]*|[Ss][Ee][Cc][Rr][Ee][Tt][A-Za-z_]*|[Tt][Oo][Kk][Ee][Nn][A-Za-z_]*|[A-Za-z_]*[Kk][Ee][Yy]|[Aa][Uu][Tt][Hh][Oo][Rr][Ii][Zz][Aa][Tt][Ii][Oo][Nn])(["'"'"']?[=:] *["'"'"']?)[^ "'"'"',;}]+/\1\2***REDACTED***/g' \
    -e 's#(://[^:/@ ]+:)[^@ ]+@#\1***REDACTED***@#g'
}
