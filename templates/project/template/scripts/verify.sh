#!/usr/bin/env bash
# Is this deployment working? The checks to run after every deploy (runbook/06), as one command.
# Read-only. Prints one line per check: ok, warn (look at it) or FAIL (something is wrong).
# Exits 1 if any check FAILs; warnings never fail. `scripts/deploy.sh` runs this and rolls back
# on a FAIL.
#
#   scripts/verify.sh [--since 10m]
#
# Environment: HTTP_PORT (default 8080); VERIFY_URL (the public address, e.g. https://app.example.org/;
# skipped when empty); VERIFY_TIMEOUT (seconds to let services start and the application answer, default 90).
source "$(dirname "$0")/lib.sh"

SINCE="10m"
[[ "${1:-}" == "--since" ]] && SINCE="${2:?usage: scripts/verify.sh [--since 10m]}"
TIMEOUT="${VERIFY_TIMEOUT:-90}"
fails=0
ok()   { printf 'ok    %s\n' "$*"; }
warn() { printf 'warn  %s\n' "$*"; }
bad()  { printf 'FAIL  %s\n' "$*"; fails=$((fails + 1)); }

# 1. Every service is running and, where it has a healthcheck, healthy. A service that is still
#    starting gets until the deadline; a one-shot service that exited with status 0 is fine.
check_services() {
  local deadline=$((SECONDS + TIMEOUT)) rows pending problems count
  while :; do
    rows="$(dc ps -a --format '{{.Service}}|{{.State}}|{{.Health}}|{{.ExitCode}}' 2>/dev/null)" \
      || { bad "services: docker compose ps failed"; return; }
    [[ -n "$rows" ]] || { bad "services: nothing is running"; return; }
    pending="$(awk -F'|' '$2=="restarting" || $2=="created" || $3=="starting" {print $1}' <<<"$rows")"
    [[ -z "$pending" ]] && break
    (( SECONDS >= deadline )) && break
    sleep 3
  done
  problems="$(awk -F'|' '{
      s = $2; if ($3 != "") s = s "/" $3
      if (($2 != "running" && !($2 == "exited" && $4 == 0)) || $3 == "unhealthy" || $3 == "starting") print $1 " (" s ")"
    }' <<<"$rows" | paste -sd, - | sed 's/,/, /g')"
  count="$(wc -l <<<"$rows" | tr -d ' ')"
  if [[ -n "$problems" ]]; then bad "services: not healthy: $problems"; else ok "services: all $count running or finished cleanly"; fi
}

# 2. The application answers, and its dependencies (database, migrations) are in order. A slow
#    first answer (right after a start, or on a busy host) is retried until the same deadline.
check_ready() {
  local url="http://127.0.0.1:${HTTP_PORT:-8080}/health/ready" body="" deadline=$((SECONDS + TIMEOUT))
  while :; do
    if body="$(curl -fsS --max-time 10 "$url" 2>&1)" && grep -Eq '"status": *"ok"' <<<"$body"; then
      ok "ready: $url answers ok"; return
    fi
    (( SECONDS >= deadline )) && break
    sleep 3
  done
  bad "ready: $url did not answer ok (${body:-no answer})"
}

# 3. The public address works through the real name and certificate (only when VERIFY_URL is set).
check_public() {
  if [[ -z "${VERIFY_URL:-}" ]]; then
    printf 'skip  public address: set VERIFY_URL to check it\n'
  elif curl -fsSI --max-time 15 "$VERIFY_URL" >/dev/null 2>&1; then
    ok "public: $VERIFY_URL answers"
  else
    bad "public: $VERIFY_URL does not answer (DNS, firewall, certificate or Nginx: runbook/07)"
  fi
}

# 4. No new errors in the application's log since the deploy.
check_errors() {
  local n
  n="$(dc logs backend --since "$SINCE" --no-log-prefix 2>/dev/null | grep -c '"level":"ERROR"' || true)"
  if [[ "$n" == "0" ]]; then ok "errors: none in the backend log in the last $SINCE"
  else warn "errors: $n ERROR lines in the backend log in the last $SINCE (docker compose logs backend --since $SINCE)"; fi
}

# 5. What the last deploy did. A rollback leaves the old version running, which is easy to miss.
check_history() {
  local last
  last="$(tail -n 1 "$DEPLOY_DIR/history.log" 2>/dev/null || true)"
  if [[ -z "$last" ]]; then warn "deploys: no history yet"
  elif [[ "$last" == *FAILED* ]]; then warn "deploys: the last deploy rolled back: $last"
  else ok "deploys: $last"; fi
}

# 6. Disk space: the usual cause of a sudden, odd failure.
check_disk() {
  local path free
  for path in / "${BACKUP_DIR:-}"; do
    [[ -n "$path" && -d "$path" ]] || continue
    free="$(df -P "$path" | awk 'NR==2 {gsub("%", "", $5); print 100 - $5}')"
    if (( free < 5 )); then bad "disk: $path has $free% free"
    elif (( free < 15 )); then warn "disk: $path has $free% free"
    else ok "disk: $path has $free% free"; fi
  done
}

# 7. A backup that succeeded within a day (the alert fires after 26 hours).
check_backup() {
  local ts age
  ts="$(awk '$1=="backup_last_success_timestamp_seconds" {print $2}' "$METRICS_DIR/backup.prom" 2>/dev/null || true)"
  if [[ -z "$ts" ]]; then warn "backup: none recorded yet"; return; fi
  age=$(( ($(date +%s) - ts) / 3600 ))
  if (( age > 26 )); then warn "backup: the last success was $age hours ago"; else ok "backup: last success $age hours ago"; fi
}

check_services; check_ready; check_public; check_errors; check_history; check_disk; check_backup
if (( fails > 0 )); then echo "verify: $fails check(s) FAILED"; exit 1; fi
echo "verify: all checks passed"
