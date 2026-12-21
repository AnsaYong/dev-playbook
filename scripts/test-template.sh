#!/usr/bin/env bash
# Prove one template variant works end to end (roadmap phase 1). Needs Docker, Compose, copier.
# Usage: scripts/test-template.sh <django|fastapi> <multi_tenant: true|false> <keycloak: true|false> [tls: true|false]
# Set KEEP=1 to leave the stack and the rendered project behind for debugging.
set -euo pipefail

FRAMEWORK="${1:?framework}"; MT="${2:?multi_tenant}"; KC="${3:?use_keycloak}"; TLS="${4:-false}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NAME="pbtest-$FRAMEWORK-mt$MT-kc$KC"
[[ "$TLS" == "true" ]] && NAME="$NAME-tls"
WORK="$(mktemp -d)"
SLUG="$(echo "$NAME" | tr '[:upper:]' '[:lower:]')"
APP="$WORK/$NAME"
# The Makefile exports these for real users; the dev containers run as them (Linux bind mounts).
export HOST_UID="$(id -u)" HOST_GID="$(id -g)"
export HTTP_PORT="${HTTP_PORT:-18080}"
export HTTPS_PORT="${HTTPS_PORT:-18443}"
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
  -d backend_framework="$FRAMEWORK" -d multi_tenant="$MT" -d use_keycloak="$KC" -d use_tls="$TLS" \
  "$ROOT/templates/project" "$APP"
cd "$APP"
for f in docs/BRIEF.md docs/THREAT_MODEL.md docs/RELEASING.md .github/pull_request_template.md .github/ISSUE_TEMPLATE/story.yml loadtest/smoke.js scripts/api-diff.sh scripts/verify.sh scripts/diagnose.sh scripts/supply-chain.sh scripts/privacy.sh CLAUDE.md .claude/settings.json .claude/commands/propagate.md .claude/commands/self-review.md .claude/commands/retire.md .claude/commands/audit-readiness.md .claude/context/REVIEW_STANDARDS.md scripts/check-claude-md.sh docs/PRIVACY.md docs/SUPPORT.md .github/ISSUE_TEMPLATE/support.yml docs/ACCESS.md docs/RISKS.md docs/DEPENDENCIES.md docs/READINESS.md cliff.toml \
  frontend/package-lock.json frontend/eslint.config.js runbook/README.md runbook/01-host-baseline.md runbook/02-filesystem-layout.md runbook/03-first-deploy.md runbook/04-deploy-and-rollback.md runbook/05-certificates.md runbook/06-monitoring-and-verification.md runbook/07-troubleshooting.md runbook/08-variations.md runbook/09-existing-server.md runbook/host-setup.sh runbook/firewall.sh "runbook/logrotate/$SLUG" frontend/tsconfig.json frontend/tsconfig.app.json frontend/tsconfig.node.json frontend/README.md backend/README.md frontend/src/App.tsx frontend/src/api/schema.d.ts frontend/src/api/types.ts scripts/openapi.sh scripts/api-types.sh scripts/export-images.sh .claude/README.md docs/DIAGRAMS.md scripts/README.md monitoring/README.md nginx/README.md .github/README.md; do
  [[ -s "$f" ]] || { echo "missing from the generated project: $f" >&2; exit 1; }
done
[[ -e .claude/rules/.gitkeep && -e .claude/skills/.gitkeep && -e .claude/agents/.gitkeep ]] || { echo "missing: .claude/rules, skills or agents" >&2; exit 1; }   # empty on purpose, so -e not -s
! grep -n '{{\|{%' docs/*.md || { echo "unrendered template tags in docs" >&2; exit 1; }
sed -e 's/CHANGE_ME[^ ]*/ci-only-not-a-secret-0123456789abcdefghij/' \
    -e "s/^HTTP_PORT=.*/HTTP_PORT=$HTTP_PORT/" -e "s/^HTTPS_PORT=.*/HTTPS_PORT=$HTTPS_PORT/" \
    -e "s#^REGISTRY=.*#REGISTRY=localhost:$REGISTRY_PORT/pbtest#" .env.example > .env
set -a; # shellcheck disable=SC1091
source .env; set +a
unset APP_TAG # deploy.sh decides the tag, as on a server

dc() { docker compose -f compose.yml "$@"; }
# set -e ignores a failing "! cmd" (it never stops the script), so negative checks use this.
must_fail() { if "$@" >/dev/null 2>&1; then echo "expected this to fail: $*" >&2; exit 1; fi; }
dcdev() { docker compose -f compose.yml -f compose.dev.yml "$@"; }
admin_sql() { dc exec -T db psql -v ON_ERROR_STOP=1 -U "$DB_ADMIN_USER" -d "$POSTGRES_DB" -tAc "$1"; }
# Connects over TCP with the app's password, exactly as the application does.
app_sql() {
  dc exec -T -e PGPASSWORD="$POSTGRES_PASSWORD" db \
    psql -v ON_ERROR_STOP=1 -h db -U "$POSTGRES_USER" -d "$POSTGRES_DB" -tAc "$1"
}

step "agent instructions: CLAUDE.md and .claude/ match the repository, and a stale reference is caught"
python3 -c "import json; json.load(open('.claude/settings.json'))"
scripts/check-claude-md.sh
must_fail scripts/check-claude-md.sh --final          # a fresh project still has FILL markers
cp CLAUDE.md "$WORK/CLAUDE.md.orig"
printf '\nSee `docs/NO_SUCH_FILE.md` and run `make no-such-target`.\n' >> CLAUDE.md
must_fail scripts/check-claude-md.sh                  # references to things that do not exist
cp "$WORK/CLAUDE.md.orig" CLAUDE.md
scripts/check-claude-md.sh
# The READMEs are checked the same way: a command or file that no longer exists is caught.
cp backend/README.md "$WORK/backend-README.md.orig"
printf '\nRun `make no-such-target`.\n' >> backend/README.md
must_fail scripts/check-claude-md.sh
cp "$WORK/backend-README.md.orig" backend/README.md
scripts/check-claude-md.sh

step "documentation: every file in the operational folders is named in the README that covers it"
python3 -I - <<'PY'
import os, sys
scope = {"": ["README.md"], "scripts": ["scripts/README.md", "README.md"], "monitoring": ["monitoring/README.md", "README.md"],
         "nginx": ["nginx/README.md", "README.md"], ".github": [".github/README.md", "README.md"],
         ".claude": [".claude/README.md", "README.md"], "runbook": ["runbook/README.md", "README.md"],
         "db": ["README.md"], "loadtest": ["README.md"], "keycloak": ["README.md"]}
text = {k: "\n".join(open(f).read() for f in v if os.path.exists(f)) for k, v in scope.items()}
missing = []
for top, readmes in scope.items():
    root = top or "."
    for dirpath, dirs, files in os.walk(root):
        dirs[:] = [d for d in dirs if d not in ("node_modules", ".git", "reports")] if top else []
        for name in files:
            if name == ".gitkeep":
                continue
            rel = os.path.join(dirpath, name)[2:] if dirpath.startswith("./") else os.path.join(dirpath, name)
            stem = name.rsplit(".", 1)[0]
            parent = os.path.basename(dirpath) + "/"
            if name in text[top] or stem in text[top] or (top and parent in text[top] and dirpath != root):
                continue
            missing.append(rel)
if missing:
    print("files not named in any README:\n  " + "\n  ".join(missing), file=sys.stderr)
    sys.exit(1)
PY

step "diagrams: every Mermaid block in the generated docs parses, and a broken one is caught"
docs_md=(); for f in docs/*.md README.md; do docs_md+=("/p/$f"); done
mm_run() { # mm_run <markdown files...>: run Mermaid's parser over them in a Node container
  docker run --rm -v "$ROOT/scripts/check-mermaid.mjs:/w/check-mermaid.mjs:ro" -v "$PWD:/p:ro" -v "$WORK:/work:ro" -w /w node:20-slim sh -c \
    'cp check-mermaid.mjs /tmp/ && cd /tmp && npm init -y >/dev/null && npm i --silent --no-audit --no-fund mermaid@11.4.1 jsdom@25 >/dev/null 2>&1 && node check-mermaid.mjs "$@"' sh "$@"
}
out="$(mm_run "${docs_md[@]}" 2>&1)" || { echo "$out"; exit 1; }
tail -1 <<<"$out"
printf '# x\n\n```mermaid\nflowchart LR\n  A -->\n```\n' > "$WORK/broken.md"
if mm_run /work/broken.md >/dev/null 2>&1; then echo "a broken diagram was accepted" >&2; exit 1; fi

step "server runbook: documented paths agree with the scripts, the logrotate rule is valid, and a stale reference is caught"
# Cron output goes to a folder the deploy user owns, never straight into /var/log (a job running as
# that user cannot create a file there), and every place that names it says the same thing.
grep -q "/var/log/$SLUG/backup.log" docs/RUNBOOK.md scripts/backup.sh runbook/06-monitoring-and-verification.md
grep -q "/var/log/$SLUG/restore-test.log" docs/RUNBOOK.md scripts/restore-test.sh
must_fail grep -rqE "/var/log/$SLUG-" docs scripts runbook
# The rotation rule is read by the real logrotate (dry run: reads the file, changes nothing).
lr_out="$(docker run --rm -v "$PWD/runbook/logrotate/$SLUG:/cfg/lr:ro" ubuntu:24.04 sh -c \
  "apt-get update -qq && apt-get install -y -qq logrotate >/dev/null 2>&1 && useradd -M deploy \
   && cp /cfg/lr /tmp/lr && chown root:root /tmp/lr && chmod 644 /tmp/lr && mkdir -p /var/log/$SLUG \
   && logrotate --debug /tmp/lr 2>&1")"
grep -q "rotating pattern: /var/log/$SLUG/\*.log" <<<"$lr_out" || { echo "$lr_out"; exit 1; }
must_fail grep -qi "error" <<<"$lr_out"
# The runbook is held to the same standard as CLAUDE.md: a command or file that does not exist fails.
cp runbook/README.md "$WORK/runbook-README.md.orig"
printf '\nRun `make no-such-target`.\n' >> runbook/README.md
must_fail scripts/check-claude-md.sh
cp "$WORK/runbook-README.md.orig" runbook/README.md
scripts/check-claude-md.sh

step "host scripts: shellcheck is clean; host-setup is idempotent and refuses to lock you out; firewall validates and checks"
# ufw and systemd do not run in a container, so this proves the logic, not the firewall itself.
if command -v shellcheck >/dev/null; then shellcheck -x runbook/*.sh
else docker run --rm -v "$PWD/runbook:/mnt:ro" -w /mnt koalaman/shellcheck:stable -x host-setup.sh firewall.sh; fi
cat > "$WORK/host-test.sh" <<'INNER'
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq </dev/null >/dev/null
apt-get install -y -qq python3 </dev/null >/dev/null      # a real server has it; the bare image does not
fail() { echo "HOST TEST FAILED: $*" >&2; exit 1; }
expect_fail() { if "$@" >/dev/null 2>&1; then fail "should have failed: $*"; fi; }
export PROJECT_DIR=/opt/$SLUG
mkdir -p /etc/docker && echo '{"bip": "10.200.0.1/16"}' > /etc/docker/daemon.json   # an existing setting to keep

out="$(/rb/host-setup.sh --check || true)"; grep -q '^MISSING  packages' <<<"$out" || fail "check missed packages"
expect_fail /rb/host-setup.sh --check
[[ ! -e /home/deploy ]] || fail "--check changed the host"

# No SSH key yet: everything else is done, but passwords are NOT turned off.
out="$(/rb/host-setup.sh || true)"
grep -q '^FAILED   SSH' <<<"$out" || fail "ssh hardening applied without a key: $out"
[[ ! -e /etc/ssh/sshd_config.d/10-hardening.conf ]] || fail "ssh drop-in written without a key"
grep -q '^TODO     user deploy has an authorized SSH key' <<<"$out" || fail "no key reminder"

grep -q '^later    log rotation' <<<"$out" || fail "should wait for the first deploy: $out"
mkdir -p "$PROJECT_DIR/runbook/logrotate"; cp "/proj/runbook/logrotate/$SLUG" "$PROJECT_DIR/runbook/logrotate/"   # the first deploy
echo "ssh-ed25519 AAAATEST test" > /home/deploy/.ssh/authorized_keys
/rb/host-setup.sh >/dev/null || fail "second run failed"
grep -q 'PasswordAuthentication no' /etc/ssh/sshd_config.d/10-hardening.conf || fail "ssh drop-in missing"
python3 -c 'import json;d=json.load(open("/etc/docker/daemon.json"));assert d["bip"]=="10.200.0.1/16" and d["log-opts"]["max-size"]=="10m" and d["live-restore"] is True' || fail "daemon.json not merged"
[[ "$(stat -c '%a %U' /var/backups/$SLUG)" == "700 deploy" ]] || fail "backup folder wrong"
[[ "$(stat -c '%a %U' /var/log/$SLUG)" == "750 deploy" ]] || fail "log folder wrong"
cmp "/proj/runbook/logrotate/$SLUG" "/etc/logrotate.d/$SLUG" || fail "logrotate file not installed"

# Third run changes nothing; --check passes everything except Docker itself, which is manual.
out="$(/rb/host-setup.sh)"; ! grep -qE '^(fixed|FAILED)' <<<"$out" || fail "not idempotent: $out"
out="$(/rb/host-setup.sh --check || true)"
! grep -q '^MISSING' <<<"$out" || fail "check reports missing after apply: $out"
grep -q '^TODO     Docker Engine' <<<"$out" || fail "docker reminder missing"
echo "tamper" >> /etc/logrotate.d/$SLUG
grep -q '^MISSING  log rotation' <<<"$(/rb/host-setup.sh --check || true)" || fail "drift not detected"

# firewall.sh, with ufw replaced by a recorder
mkdir -p /shim; export UFW_STATUS=/tmp/ufw.status
printf '#!/bin/sh\necho "ufw $*" >> /tmp/ufw.log\n[ "$1" = status ] && cat "$UFW_STATUS"\nexit 0\n' > /shim/ufw; chmod +x /shim/ufw
export PATH="/shim:$PATH" ADMIN_RANGE=203.0.113.0/24
expect_fail env -u ADMIN_RANGE /rb/firewall.sh --dry-run
for bad in 300.1.1.0/24 203.0.113.0/33 not-a-range 203.0.113.0; do expect_fail env ADMIN_RANGE=$bad /rb/firewall.sh --dry-run; done
out="$(/rb/firewall.sh --dry-run)"
grep -q '^ufw allow from 203.0.113.0/24 to any port 22 proto tcp$' <<<"$out" || fail "ssh rule missing"
grep -q '^ufw allow 443/tcp$' <<<"$out" && grep -q '^ufw allow 80/tcp$' <<<"$out" || fail "web rules missing"
[[ "$(tail -1 <<<"$out")" == "ufw --force enable" ]] || fail "enable must come last"
! grep -q 'port 80\|allow 80/tcp' <<<"$(ALLOW_HTTP=0 /rb/firewall.sh --dry-run)" || fail "ALLOW_HTTP=0 kept port 80"
[[ ! -e /tmp/ufw.log ]] || fail "dry run called ufw"

# The lock-out guard: connected from outside the range -> refused, ufw never called.
expect_fail env SSH_CONNECTION="198.51.100.7 5555 10.0.0.1 22" /rb/firewall.sh
[[ ! -e /tmp/ufw.log ]] || fail "guard let ufw run"
: > "$UFW_STATUS"
SSH_CONNECTION="203.0.113.9 5555 10.0.0.1 22" /rb/firewall.sh >/dev/null || fail "in-range apply failed"
grep -q '^ufw allow from 203.0.113.0/24 to any port 22 proto tcp$' /tmp/ufw.log || fail "apply did not add the ssh rule"
FORCE=1 SSH_CONNECTION="198.51.100.7 5555 10.0.0.1 22" /rb/firewall.sh >/dev/null || fail "FORCE did not override"

good='Status: active
Logging: on (low)
Default: deny (incoming), allow (outgoing), disabled (routed)

To                         Action      From
--                         ------      ----
22/tcp                     ALLOW IN    203.0.113.0/24
443/tcp                    ALLOW IN    Anywhere
80/tcp                     ALLOW IN    Anywhere'
echo "$good" > "$UFW_STATUS"; /rb/firewall.sh --check >/dev/null || fail "good rules rejected"
echo "$good" | sed 's#22/tcp .*#22/tcp                     ALLOW IN    Anywhere#' > "$UFW_STATUS"
expect_fail /rb/firewall.sh --check
echo "$good" | sed 's/^Status: active/Status: inactive/' > "$UFW_STATUS"; expect_fail /rb/firewall.sh --check
echo "$good" | sed 's/deny (incoming)/allow (incoming)/' > "$UFW_STATUS"; expect_fail /rb/firewall.sh --check
echo HOST TESTS OK
INNER
docker run --rm -e SLUG="$SLUG" -v "$PWD:/proj:ro" -v "$PWD/runbook:/rb:ro" -v "$WORK/host-test.sh:/host-test.sh:ro" ubuntu:24.04 bash /host-test.sh \
  | tail -n 3 | tee "$WORK/host-test.out"
grep -q "HOST TESTS OK" "$WORK/host-test.out"

step "lint and tests (dev image, PostgreSQL 16)"
dcdev build --quiet test
# Through make, as a developer runs them (on Linux this also proves file permissions).
make lint
make test
dcdev down -v >/dev/null 2>&1

step "dev stack: frontend installs from the lockfile, nothing is root-owned, uploads can be written"
dcdev up -d frontend
curl -fsS --retry 120 --retry-delay 5 --retry-all-errors -o /dev/null http://localhost:5173/
# Files only: Docker itself creates the empty mount-point folders (node_modules, media) as root on Linux.
[[ -z "$(find frontend backend -user root -not -type d 2>/dev/null | head -1)" ]] \
  || { echo "root-owned files in the project:" >&2; find frontend backend -user root -not -type d >&2; exit 1; }
dcdev run --rm --no-deps backend sh -c 'mkdir -p "$MEDIA_ROOT" && touch "$MEDIA_ROOT/probe"'
dcdev down -v >/dev/null 2>&1

step "API compatibility: additive passes, a removed field fails, the '!' override passes"
git init -q && git add -A && git -c user.name=test -c user.email=test@example.com commit -qm base && git branch -M main
scripts/api-diff.sh main >/dev/null
if [[ "$FRAMEWORK" == "django" ]]; then
  python3 - <<'PY'
p = "backend/core/urls.py"; s = open(p).read()
open(p, "w").write(s.replace('    path("me/", views.me, name="me"),\n', '    path("me/", views.me, name="me"),\n    path("extra/", views.me, name="extra"),\n'))
PY
else
  printf '\n\n@router.get("/extra")\ndef extra() -> dict[str, str]:\n    return {}\n' >> backend/app/api.py
fi
scripts/api-diff.sh main >/dev/null          # a new endpoint is not breaking
git checkout -q -- .
if [[ "$FRAMEWORK" == "django" ]]; then
  sed -i.bak '/is_staff = serializers/d' backend/core/views.py && rm backend/core/views.py.bak
else
  sed -i.bak '/    roles: list\[str\]/d; s/, roles=list(principal.roles)//' backend/app/api.py && rm backend/app/api.py.bak
fi
must_fail scripts/api-diff.sh main   # a removed response field is breaking
ALLOW_BREAKING=1 scripts/api-diff.sh main >/dev/null
git checkout -q -- .
git worktree prune

step "TypeScript: the API types are current, a type error fails lint, and a backend change reaches the frontend as one"
scripts/api-types.sh --check
printf 'export const broken: number = "not a number";\n' > frontend/src/broken.ts
must_fail make lint                       # tsc is part of lint
rm frontend/src/broken.ts
# The backend stops returning `username`, which frontend/src/api/types.ts relies on.
if [[ "$FRAMEWORK" == "django" ]]; then
  sed -i.bak '/username = serializers/d' backend/core/views.py && rm backend/core/views.py.bak
else
  sed -i.bak '/^    username: str$/d' backend/app/api.py && rm backend/app/api.py.bak
fi
must_fail scripts/api-types.sh --check    # the committed types are now out of date
scripts/api-types.sh                      # make api-types
must_fail make lint                       # ...and tsc names the place that still uses the field
git checkout -q -- .
scripts/api-types.sh --check

step "boot the production-like stack"
# With TLS, nginx cannot start before a certificate exists (on a server: before the first deploy).
[[ "$TLS" == "true" ]] && scripts/tls-init.sh dummy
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
must_fail app_sql "CREATE TABLE should_not_exist (id int)"

if [[ "$TLS" == "true" ]]; then
  step "TLS: https serves with HSTS, http redirects, nginx config is valid, certbot renewal runs"
  curl -fsSk "https://localhost:$HTTPS_PORT/health/ready" >/dev/null
  curl -sSkI "https://localhost:$HTTPS_PORT/" | grep -qi '^strict-transport-security'
  [[ "$(curl -s -o /dev/null -w '%{http_code}' "http://localhost:$HTTP_PORT/")" == "301" ]]
  curl -fsS "http://localhost:$HTTP_PORT/health/ready" >/dev/null   # health checks stay on plain http
  dc exec -T nginx nginx -t
  # The temporary certificate is not certbot's, so there is nothing to renew: this proves the
  # command in the certbot service runs. Real renewal needs a public domain and is not tested.
  renew_out="$(dc run --rm --no-deps --entrypoint certbot certbot renew --dry-run 2>&1)" \
    || { echo "$renew_out" >&2; exit 1; }
  grep -q "No simulated renewals" <<<"$renew_out" || { echo "$renew_out" >&2; exit 1; }
fi

step "performance: the k6 load test meets its latency and error budget (short run)"
# CI keeps the default budget; a busy laptop can set P95_MS higher (P95_MS=1500 scripts/test-template.sh ...).
dc run --rm -e VUS=5 -e DURATION=10s -e P95_MS="${P95_MS:-500}" k6

step "supply chain: SBOMs are written and the licence check passes, and fails when told a restricted licence is not allowed"
IMAGES="$(dc config --images | grep -E -- '-(backend|nginx):')"
[[ "$(wc -l <<<"$IMAGES")" -eq 2 ]]
scripts/supply-chain.sh $IMAGES
for f in sbom/*.cdx.json; do
  python3 -c "import json,sys; d=json.load(open(sys.argv[1])); assert d['bomFormat']=='CycloneDX' and d['components'], sys.argv[1]" "$f"
done
[[ "$(ls sbom/*.cdx.json | wc -l)" -eq 2 ]]
# The backend carries LGPL libraries (psycopg), so a policy of "no HIGH" must make the script fail.
must_fail env LICENSE_FAIL_ON=HIGH scripts/supply-chain.sh "$(grep -- '-backend:' <<<"$IMAGES")"

step "privacy: audit rows can be exported, erased and purged, and the append-only trigger comes back on"
if [[ "$FRAMEWORK" == "fastapi" ]]; then T=audit_event; A=actor; else T=core_auditevent; A=actor_username; fi
admin_sql "INSERT INTO $T (created_at, action, $A, target, ip_address, detail) VALUES
  (now(), 'login', 'alice', 'alice', '203.0.113.7', '{\"k\":1}'),
  (now(), 'login', 'bob', 'bob', '203.0.113.8', '{}'),
  (now() - interval '30 months', 'login', 'bob', 'bob', '203.0.113.9', '{}')"
[[ "$(scripts/privacy.sh export-actor alice | python3 -c 'import json,sys; r=json.load(sys.stdin); print(len(r), r[0]["actor"])')" == "1 alice" ]]
scripts/privacy.sh erase-actor alice
[[ "$(admin_sql "SELECT count(*) FROM $T WHERE $A='alice' OR target='alice'")" == "0" ]]
[[ "$(admin_sql "SELECT count(*) FROM $T WHERE $A='erased' AND ip_address IS NULL")" == "1" ]]
[[ "$(admin_sql "SELECT count(*) FROM $T WHERE $A='bob'")" == "2" ]]
scripts/privacy.sh purge-audit 12
[[ "$(admin_sql "SELECT count(*) FROM $T WHERE $A='bob'")" == "1" ]]
must_fail admin_sql "DELETE FROM $T"   # the trigger is back on
must_fail scripts/privacy.sh purge-audit 0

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

step "monitoring: targets are scraped, rules evaluate, dashboard loads and its queries run"
MON="postgres-exporter cadvisor prometheus alertmanager grafana"
[[ "$TLS" == "true" ]] && MON="$MON blackbox"
# node-exporter needs the host's root filesystem as a shared mount, which Docker Desktop on macOS lacks.
NODE=yes; [[ "$(uname)" == "Darwin" ]] && NODE=no
[[ "$NODE" == "yes" ]] && MON="$MON node-exporter"
mkdir -p .metrics   # as make monitoring and lib.sh do; otherwise Docker creates it as root
dc --profile monitoring up -d $MON
python3 - "$TLS" "$NODE" <<'PYEND'
import base64, json, os, sys, time, urllib.parse, urllib.request

tls = sys.argv[1] == "true"
node = sys.argv[2] == "yes"


def get(url, auth=None):
    req = urllib.request.Request(url)
    if auth:
        req.add_header("Authorization", "Basic " + base64.b64encode(auth.encode()).decode())
    with urllib.request.urlopen(req, timeout=10) as response:
        return json.load(response)


def prom(path):
    return get("http://localhost:9090/api/v1/" + path)


wanted = {"backend", "postgres", "cadvisor", "prometheus"}
wanted |= {"tls"} if tls else set()
wanted |= {"node"} if node else set()
deadline = time.time() + 240
while True:
    try:
        up = {t["labels"]["job"]: t["health"] for t in prom("targets")["data"]["activeTargets"]}
        rules = [r for g in prom("rules")["data"]["groups"] for r in g["rules"]]
        ready = (
            wanted <= {j for j, h in up.items() if h == "up"}
            and bool(rules)
            and all(r["health"] != "unknown" for r in rules)
        )
    except Exception as exc:
        ready, up, rules = False, {"error": str(exc)}, []
    if ready or time.time() > deadline:
        break
    time.sleep(5)
missing = sorted(wanted - {j for j, h in up.items() if h == "up"})
assert not missing, f"targets not up: {missing} (all: {up})"
bad = [r["name"] + ": " + r.get("lastError", "") for r in rules if r["health"] != "ok"]
assert not bad, f"rules failing: {bad}"
print(f"{len(rules)} rules evaluate; targets up: {sorted(wanted)}")

auth = "admin:" + os.environ["GRAFANA_ADMIN_PASSWORD"]
deadline = time.time() + 90
while True:
    try:
        found = get("http://localhost:3000/api/search?query=overview", auth)
    except Exception:
        found = []
    if found:
        break
    assert time.time() < deadline, "dashboard was not provisioned into Grafana"
    time.sleep(3)
print("Grafana dashboard:", found[0]["title"])

dash = json.load(open("monitoring/grafana/dashboards/app.json"))
for panel in dash["panels"]:
    for target in panel["targets"]:
        result = prom("query?query=" + urllib.parse.quote(target["expr"]))
        assert result["status"] == "success", f"{panel['title']}: {result}"
print(f"{len(dash['panels'])} dashboard panels: every query is valid")
PYEND
dc --profile monitoring rm -sf prometheus alertmanager grafana cadvisor node-exporter blackbox >/dev/null 2>&1 || true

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

step "backup retries a dump that fails for a moment, and still fails when it keeps failing"
# A stand-in for docker that makes pg_dump on the app database fail: once, or every time.
SHIM="$WORK/shim"; mkdir -p "$SHIM"
cat > "$SHIM/docker" <<SH
#!/usr/bin/env bash
if [[ "\$*" == *"exec -T db pg_dump"* ]]; then
  if [[ "\${SHIM_MODE:-}" == always || ! -e "$WORK/shim-failed-once" ]]; then
    touch "$WORK/shim-failed-once"; echo "pg_dump: error: simulated failure" >&2; exit 1
  fi
fi
exec "$(command -v docker)" "\$@"
SH
chmod +x "$SHIM/docker"
BACKUP_RETRY_SECONDS=1 PATH="$SHIM:$PATH" scripts/backup.sh 2>&1 | tee "$WORK/retry.log"
grep -q "retrying in 1s" "$WORK/retry.log"
grep -q "attempt 2 of 3" "$WORK/retry.log"
[[ -z "$(ls backups/*.partial 2>/dev/null)" ]]
if BACKUP_RETRY_SECONDS=1 SHIM_MODE=always PATH="$SHIM:$PATH" scripts/backup.sh >"$WORK/retry-fail.log" 2>&1; then
  echo "a backup that always fails must not succeed" >&2; exit 1
fi
grep -q "failed after 3 attempts" "$WORK/retry-fail.log"
[[ -z "$(ls backups/*.partial 2>/dev/null)" ]]
scripts/backup.sh   # a normal backup afterwards, so the metric and the files are good again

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
[[ "$TLS" == "true" ]] && scripts/tls-init.sh dummy   # as on a real server: certificate, then first deploy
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
  cat > backend/core/migrations/0002_release_marker.py <<'EOF'
from django.db import migrations


class Migration(migrations.Migration):
    dependencies = [("core", "0001_audit_event")]
    operations = [migrations.RunSQL("CREATE TABLE release_marker (id int)")]
EOF
  ENTRYPOINT_FILE=backend/config/wsgi.py
else
  cat > backend/migrations/versions/0003_release_marker.py <<'EOF'
from alembic import op

revision = "0003"
down_revision = "0002"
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

step "verify and diagnose: a healthy deployment passes, a broken one fails, and the report hides secrets"
scripts/verify.sh
make verify >/dev/null
out="$(VERIFY_URL="http://localhost:$HTTP_PORT/" scripts/verify.sh)"
grep -q "public: http://localhost:$HTTP_PORT/ answers" <<<"$out"
dc stop backend >/dev/null
must_fail env VERIFY_TIMEOUT=5 scripts/verify.sh
out="$(VERIFY_TIMEOUT=5 scripts/verify.sh 2>&1 || true)"
grep -q "^FAIL  services" <<<"$out"                   # the stopped service is named
grep -q "^FAIL  ready" <<<"$out"                      # and the readiness check fails too
dc start backend >/dev/null
for _ in $(seq 1 30); do curl -fsS "http://localhost:$HTTP_PORT/health/ready" >/dev/null 2>&1 && break; sleep 4; done
scripts/verify.sh
# The report exists, is private, has the sections an operator needs, and holds none of the secrets in .env.
report="$(DIAGNOSE_DIR="$WORK/diagnose" scripts/diagnose.sh | sed -n 's/^diagnose: report written to //p')"
[[ -s "$report" ]]
[[ "$(stat -c %a "$report" 2>/dev/null || stat -f %Lp "$report")" == "600" ]]
grep -q "^## services" "$report" && grep -q "^## container logs" "$report" && grep -q "^## disk" "$report"
for secret in "$POSTGRES_PASSWORD" "$DB_ADMIN_PASSWORD" "$DB_MIGRATOR_PASSWORD"; do
  [[ -n "$secret" && "$secret" != CHANGE_ME ]] || continue
  must_fail grep -qF -- "$secret" "$report"
done
# The filter itself: values after secret-looking names and the password in a URL are hidden.
redacted="$(printf 'password=hunter2 {"api_key": "abc123"} postgres://app:s3cret@db/app\n' | (source scripts/lib.sh; redact))"
must_fail grep -E "hunter2|abc123|s3cret" <<<"$redacted"
grep -q "REDACTED" <<<"$redacted"

step "deploy without a registry: images come from a file, a bad file is refused, rollback works offline"
mkdir -p "$WORK/img"
scripts/export-images.sh v1.1.0 "$WORK/img/rel.tar.gz" >/dev/null
[[ -s "$WORK/img/rel.tar.gz" && -s "$WORK/img/rel.tar.gz.sha256" ]]
# From here the registry is gone and the release's images are not on the host.
docker stop "$NAME-registry" >/dev/null
APP_TAG=v1.1.0 dc config --images | grep -E ":v1\.1\.0$" | xargs docker rmi -f >/dev/null
# A file that lacks the tag, and a file that was changed, are refused before anything is touched.
must_fail env IMAGES_FILE="$WORK/img/rel.tar.gz" scripts/deploy.sh v9.9.9
expect_live v1.0.0
# A checksum that cannot match (all zeros), whatever the real one is.
cp "$WORK/img/rel.tar.gz" "$WORK/img/bad.tar.gz"
printf '%064d  bad.tar.gz\n' 0 > "$WORK/img/bad.tar.gz.sha256"
must_fail env IMAGES_FILE="$WORK/img/bad.tar.gz" scripts/deploy.sh v1.1.0
expect_live v1.0.0
IMAGES_FILE="$WORK/img/rel.tar.gz" scripts/deploy.sh v1.1.0
expect_live v1.1.0
# The previous release's images are still on the host, so a rollback needs no registry either.
NO_PULL=1 scripts/deploy.sh --rollback
expect_live v1.0.0
# Without either variable the deploy still pulls, so it fails while the registry is stopped: the default is unchanged.
must_fail env HEALTH_TIMEOUT=10 scripts/deploy.sh v1.1.0

step "PASSED"
