#!/usr/bin/env bash
# The host firewall: deny everything inbound except SSH from your admin network, and web traffic.
#
#   ADMIN_RANGE=203.0.113.0/24 sudo -E ./firewall.sh --dry-run   print the commands; change nothing
#   ADMIN_RANGE=203.0.113.0/24 sudo -E ./firewall.sh             apply (safe to repeat)
#   ADMIN_RANGE=203.0.113.0/24 sudo -E ./firewall.sh --check     compare with the rules; exit 1 if different
#
# ADMIN_RANGE is an IPv4 range (address/bits) that you administer from: an office or a VPN.
# Set ALLOW_HTTP=0 to leave port 80 closed (only if certificates never use the HTTP challenge).
# It refuses a range that does not contain the address you are connected from, because that rule
# would cut off your own session. FORCE=1 overrides that, for when you know better.
# Docker bypasses this firewall for ports it publishes; see 01-host-baseline.md section 4.
set -euo pipefail

MODE=apply
case "${1:-}" in
  --check) MODE=check ;;
  --dry-run) MODE=dry ;;
  "") ;;
  *) echo "usage: ADMIN_RANGE=<address/bits> sudo -E $0 [--check|--dry-run]" >&2; exit 2 ;;
esac
RANGE="${ADMIN_RANGE:-}"
HTTP="${ALLOW_HTTP:-1}"

die() { echo "firewall: $*" >&2; exit 2; }
ip_int() {  # dotted quad -> integer; fails on anything else
  local a b c d
  IFS=. read -r a b c d <<<"$1"
  [[ "$a.$b.$c.$d" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]] || return 1
  a=$((10#$a)); b=$((10#$b)); c=$((10#$c)); d=$((10#$d))   # 10# so 08 is not read as octal
  ((a < 256 && b < 256 && c < 256 && d < 256)) || return 1
  echo $(((a << 24) | (b << 16) | (c << 8) | d))
}

[[ -n "$RANGE" ]] || die "set ADMIN_RANGE to the network you administer from, for example ADMIN_RANGE=203.0.113.0/24"
[[ "$RANGE" =~ ^[0-9.]+/[0-9]+$ ]] || die "ADMIN_RANGE must look like 203.0.113.0/24"
net_int="$(ip_int "${RANGE%/*}")" || die "ADMIN_RANGE has an invalid address: $RANGE"
bits="${RANGE#*/}"
((bits >= 0 && bits <= 32)) || die "ADMIN_RANGE has an invalid prefix length: $RANGE"
[[ "$bits" == 0 ]] && echo "firewall: warning: /0 lets the whole internet try SSH" >&2

# Lock-out guard: the address you are connected from must be inside the range.
if [[ "$MODE" == apply && -n "${SSH_CONNECTION:-}" && "${FORCE:-0}" != 1 ]]; then
  client="${SSH_CONNECTION%% *}"
  if client_int="$(ip_int "$client" 2>/dev/null)"; then
    mask=$(((0xFFFFFFFF << (32 - bits)) & 0xFFFFFFFF))
    (((client_int & mask) == (net_int & mask))) \
      || die "you are connected from $client, which is outside $RANGE; this would end your session (FORCE=1 to override)"
  fi
fi

rules=(
  "ufw default deny incoming"
  "ufw default allow outgoing"
  "ufw allow from $RANGE to any port 22 proto tcp"
  "ufw allow 443/tcp"
)
[[ "$HTTP" == 1 ]] && rules+=("ufw allow 80/tcp")

if [[ "$MODE" == dry ]]; then
  printf '%s\n' "${rules[@]}" "ufw --force enable"
  exit 0
fi
((EUID == 0)) || die "run as root: sudo -E $0 ${1:-}"

if [[ "$MODE" == check ]]; then
  status="$(ufw status verbose)"
  bad=0
  want() { if grep -Eq "$2" <<<"$status"; then printf 'ok       %s\n' "$1"; else printf 'MISSING  %s\n' "$1"; bad=$((bad + 1)); fi; }
  want "firewall is active"                  '^Status: active'
  want "default: deny in, allow out"         '^Default: deny \(incoming\), allow \(outgoing\)'
  want "SSH only from $RANGE"                "^22/tcp +ALLOW IN +${RANGE//./\\.}( |$)"
  want "443/tcp open"                        '^443/tcp +ALLOW IN +Anywhere( |$)'
  if [[ "$HTTP" == 1 ]]; then want "80/tcp open" '^80/tcp +ALLOW IN +Anywhere( |$)'; fi
  if grep -Eq '^22/tcp +ALLOW IN +Anywhere( |$)' <<<"$status"; then
    printf 'EXTRA    SSH is open to everyone; remove it: sudo ufw delete allow 22/tcp\n'; bad=$((bad + 1))
  fi
  echo; echo "firewall --check: $bad difference(s)"
  ((bad == 0))
  exit
fi

# Order matters: the SSH rule goes in before the firewall is switched on.
for r in "${rules[@]}"; do read -ra cmd <<<"$r"; "${cmd[@]}"; done
ufw --force enable
ufw status verbose
