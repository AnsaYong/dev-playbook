#!/usr/bin/env bash
# Keeps the agent's instructions true. Instructions rot like documentation does, and a stale rule
# is worse than none: the agent follows it. This checks, with no AI involved:
#   1. every `make <target>` named in CLAUDE.md, .claude/, the folder READMEs or runbook/ exists
#      in the Makefile;
#   2. every file or folder named in backticks exists, from the repository root or from the
#      README's own folder (unless the line says <!-- no-check -->);
#   3. CLAUDE.md still has its required sections, and is not so long that it gets skimmed;
#   4. with --final: no "FILL:" marker is left.
#
#   scripts/check-claude-md.sh [--final]
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

FINAL=0; [[ "${1:-}" == "--final" ]] && FINAL=1
FILES=(CLAUDE.md)
while IFS= read -r f; do FILES+=("$f"); done < <(find .claude -type f -name '*.md' -not -path '.claude/reports/*' | sort)
for f in frontend/README.md backend/README.md scripts/README.md monitoring/README.md nginx/README.md .github/README.md; do [[ -f "$f" ]] && FILES+=("$f"); done
while IFS= read -r f; do FILES+=("$f"); done < <(find runbook -type f -name '*.md' 2>/dev/null | sort)
problems=0
bad() { echo "check-claude-md: $*" >&2; problems=$((problems + 1)); }

[[ -f CLAUDE.md ]] || { echo "check-claude-md: CLAUDE.md is missing" >&2; exit 1; }

# 1. make targets
for f in "${FILES[@]}"; do
  while IFS= read -r t; do
    grep -Eq "^${t}:" Makefile || bad "$f names 'make $t' but the Makefile has no such target"
  done < <(grep -v 'no-check' "$f" | grep -oE '`[^`]+`' | grep -oE 'make [a-z][a-z0-9-]*' | awk '{print $2}' | sort -u)
done

# 2. paths in backticks
for f in "${FILES[@]}"; do
  while IFS= read -r p; do
    case "$p" in
      *'<'*|*'*'*|*YYYY*|*'$'*|*' '*|*'{'*|http*|/*|.env|.env.*|.deploy/*|backups/*|sbom/*|.metrics/*|node_modules/*|*.local.json) continue ;;
    esac
    p="${p%%:*}"                 # file.py:12 and file.py:name are fine
    [[ -e "$p" || -e "$(dirname "$f")/$p" ]] || bad "$f names '$p', which does not exist"
  done < <(grep -v 'no-check' "$f" | grep -oE '`[A-Za-z0-9_.-]+/[A-Za-z0-9_./-]*`|`[A-Za-z0-9_-]+\.(md|yml|yaml|sh|json|js|jsx|py|toml)`' | tr -d '`' | sort -u)
done

# 3. shape
for h in "## Never" "## Change propagation map" "## Retired approaches" "## Completion status"; do
  grep -q "^$h" CLAUDE.md || bad "CLAUDE.md lost its section '$h'"
done
lines="$(wc -l < CLAUDE.md | tr -d ' ')"
(( lines <= 300 )) || bad "CLAUDE.md is $lines lines; keep it under 200 and move reference material to docs/"
(( lines <= 200 )) || echo "check-claude-md: warning: CLAUDE.md is $lines lines (aim for under 200)" >&2

# 4. unfinished
if (( FINAL )); then
  left="$(grep -rn 'FILL:' CLAUDE.md .claude --include='*.md' 2>/dev/null | grep -v '^.claude/reports/' || true)"
  [[ -z "$left" ]] || bad "unfilled FILL: markers:"$'\n'"$left"
fi

(( problems == 0 )) && echo "check-claude-md: ok (${#FILES[@]} files)"
exit $(( problems > 0 ))
