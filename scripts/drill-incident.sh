#!/usr/bin/env bash
# Practice incident (roadmap phase 3, stage 11): break a production-like stack on purpose and
# measure what the playbook promises. Needs Docker, Compose, copier, curl, python3.
#
# Scenario "backend-stopped" (Sev 2 shaped): the backend container stops and nothing restarts it.
# It records, in seconds from the failure: when the site visibly fails, when the alert fires in
# Prometheus, when it reaches Alertmanager, and, after the runbook's recovery command, when the
# site is ready again and the alert clears. Paste the printed timeline into a postmortem
# (registers/postmortems/TEMPLATE.md).
#
# Usage: scripts/drill-incident.sh [django|fastapi]
# Not covered: delivery to a real receiver (email, Telegram), and the external uptime check,
# which by design lives outside the host.
set -euo pipefail

FRAMEWORK="${1:-django}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NAME="pbdrill-$FRAMEWORK"
WORK="$(mktemp -d)"
APP="$WORK/$NAME"
export HOST_UID="$(id -u)" HOST_GID="$(id -g)"
export HTTP_PORT="${HTTP_PORT:-18080}"

cleanup() {
  status=$?
  if [[ -d "$APP" ]]; then
    cd "$APP"
    docker compose -f compose.yml --profile monitoring down -v --remove-orphans >/dev/null 2>&1 || true
  fi
  rm -rf "$WORK"
  exit $status
}
trap cleanup EXIT

copier copy --trust --defaults --quiet --vcs-ref=HEAD \
  -d project_name="$NAME" -d project_slug="$NAME" -d backend_framework="$FRAMEWORK" \
  -d multi_tenant=false -d use_keycloak=false -d use_tls=false "$ROOT/templates/project" "$APP"
cd "$APP"
sed -e 's/CHANGE_ME[^ ]*/drill-only-not-a-secret-0123456789abcdefghij/' \
    -e "s/^HTTP_PORT=.*/HTTP_PORT=$HTTP_PORT/" -e "s#^REGISTRY=.*#REGISTRY=localhost/pbdrill#" .env.example > .env
set -a; source .env; set +a
unset APP_TAG
dc() { docker compose -f compose.yml "$@"; }

echo "== preparing the stack (not part of the timeline)"
dc build --quiet backend nginx
dc up -d --wait db
dc run --rm migrate
dc up -d --wait backend nginx
dc --profile monitoring up -d prometheus alertmanager
mkdir -p .metrics

json() { python3 -c "import json,sys; d=json.load(sys.stdin); $1"; }
prom_alert_state() {
  curl -fsS http://localhost:9090/api/v1/alerts 2>/dev/null \
    | json "a=[x['state'] for x in d['data']['alerts'] if x['labels']['alertname']=='BackendDown']; print(a[0] if a else 'none')" \
    || echo none
}
am_has_alert() {
  curl -fsS http://localhost:9093/api/v2/alerts 2>/dev/null \
    | json "print('yes' if any(x['labels']['alertname']=='BackendDown' for x in d) else 'no')" || echo no
}
site_status() { curl -s -o /dev/null -w '%{http_code}' --max-time 5 "http://localhost:$HTTP_PORT/health/ready" || true; }

# Wait until the alert machinery is quiet and the backend is being scraped.
for _ in $(seq 1 60); do
  [[ "$(curl -fsS 'http://localhost:9090/api/v1/query?query=up%7Bjob%3D%22backend%22%7D' 2>/dev/null \
    | json "r=d['data']['result']; print(r[0]['value'][1] if r else '')")" == "1" ]] && break
  sleep 5
done

START=$(date +%s)
t() { echo $(( $(date +%s) - START )); }
declare -a LINES
mark() { LINES+=("| +$(printf '%4ss' "$(t)") | $1 |"); echo "[+$(t)s] $1"; }

mark "failure injected: backend container stopped (nothing restarts it)"
dc stop backend >/dev/null

seen_site=0; seen_prom_pending=0; seen_prom_firing=0; seen_am=0
deadline=$((START + 600))
while (( $(date +%s) < deadline )); do
  if (( !seen_site )) && [[ "$(site_status)" != "200" ]]; then
    seen_site=1; mark "site visibly failing: /health/ready answers $(site_status)"
  fi
  state="$(prom_alert_state)"
  if (( !seen_prom_pending )) && [[ "$state" == "pending" || "$state" == "firing" ]]; then
    seen_prom_pending=1; mark "Prometheus: BackendDown is pending (condition true, waiting out its 2 min)"
  fi
  if (( !seen_prom_firing )) && [[ "$state" == "firing" ]]; then
    seen_prom_firing=1; mark "Prometheus: BackendDown is firing"
  fi
  if (( !seen_am )) && [[ "$(am_has_alert)" == "yes" ]]; then
    seen_am=1; mark "Alertmanager: has the alert (notification goes out after its group_wait)"
  fi
  (( seen_site && seen_prom_firing && seen_am )) && break
  sleep 3
done
(( seen_site && seen_prom_firing && seen_am )) || { echo "drill failed: the alert never arrived" >&2; printf '%s\n' "${LINES[@]}"; exit 1; }

mark "recovery command from the runbook: docker compose up -d backend"
dc up -d backend >/dev/null
for _ in $(seq 1 120); do [[ "$(site_status)" == "200" ]] && break; sleep 2; done
[[ "$(site_status)" == "200" ]] || { echo "drill failed: site did not recover" >&2; exit 1; }
mark "site ready again: /health/ready answers 200"

for _ in $(seq 1 60); do
  [[ "$(prom_alert_state)" == "none" && "$(am_has_alert)" == "no" ]] && { mark "alert resolved in Prometheus and Alertmanager"; break; }
  sleep 5
done

echo
echo "Timeline (paste into the postmortem):"
echo "| Seconds from failure | Event |"
echo "|---|---|"
printf '%s\n' "${LINES[@]}"
