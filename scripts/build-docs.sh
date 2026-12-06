#!/usr/bin/env bash
# Build Word and (optionally) PDF versions of the playbook from the Markdown sources.
# Usage: scripts/build-docs.sh [output_dir]
# Requires: pandoc (PDF additionally needs a LaTeX engine, e.g. texlive-xetex)

# -e: exit on error, unset variable, or failed pipe
# -u: treat unset variables as an error
# -o pipefail: return the exit status of the last command in the pipe that failed
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"

# Find the pandoc standalone command-line tool. Note: `pip install pandoc` installs
# an unrelated Python library, not this. Install the binary (apt/brew/winget), or
# `pip install pypandoc_binary` in an active venv, which bundles one that we can
# use as a fallback.
PANDOC="$(command -v pandoc || true)"
if [[ -z "$PANDOC" ]]; then
  for py in python python3; do
    PANDOC="$("$py" -c 'import pypandoc; print(pypandoc.get_pandoc_path())' 2>/dev/null || true)"
    [[ -n "$PANDOC" ]] && break
  done
fi
if [[ -z "$PANDOC" || ! -x "$PANDOC" ]]; then
  cat >&2 <<'EOF'
ERROR: the pandoc program was not found.
  `pip install pandoc` does NOT provide it (that is a Python library).
  Install one of:
    Ubuntu/WSL : sudo apt install pandoc
    macOS      : brew install pandoc
    Windows    : winget install JohnMacFarlane.Pandoc   (then reopen the terminal)
    No admin   : pip install pypandoc_binary            (inside an active venv)
EOF
  exit 1
fi
echo "Using pandoc: $PANDOC ($("$PANDOC" --version | head -n1))"
OUT="${1:-$ROOT/dist}"
mkdir -p "$OUT"
DATE="$(date +%Y-%m-%d)"
VERSION="$(git -C "$ROOT" describe --tags --always 2>/dev/null || echo "untracked")"

SOURCES=(
  "$ROOT/README.md"
  "$ROOT/GLOSSARY.md"
  "$ROOT"/stages/*.md
  "$ROOT"/adr/0[0-9][0-9][1-9]-*.md
  "$ROOT/registers/tool-inventory.md"
  "$ROOT/registers/project-readiness.md"
)

# The main conversion: Markdown -> Word. We use GitHub-flavored Markdown (gfm) as the input format, which is what we use for the source files. The output format is docx, which is a Word document. We include a table of contents (toc) with a depth of 2, and we set the title and subtitle metadata. The output file is written to the specified output directory.
# Uses the pandoc command to convert the Markdown sources to a Word document.
# --from gfm: specifies the input format as GitHub-flavored Markdown.
# --to docx: specifies the output format as Word document.
# --toc: includes a table of contents in the output document.
# --toc-depth=2: sets the depth of the table of contents to 2 levels.
# -o: specifies the output file path for the generated Word document.
"$PANDOC" "${SOURCES[@]}" \
  --from gfm --to docx \
  --toc --toc-depth=2 \
  --metadata title="Engineering Playbook" \
  --metadata subtitle="Version ${VERSION} — generated ${DATE}" \
  -o "$OUT/engineering-playbook.docx"
echo "Wrote $OUT/engineering-playbook.docx"

# PDF: prefer converting the .docx with LibreOffice (tables wrap properly);
# fall back to LaTeX, which can let wide tables overflow the page.
if command -v soffice >/dev/null 2>&1; then
  soffice --headless --convert-to pdf --outdir "$OUT" "$OUT/engineering-playbook.docx" >/dev/null
  echo "Wrote $OUT/engineering-playbook.pdf"
elif command -v xelatex >/dev/null 2>&1; then
  "$PANDOC" "${SOURCES[@]}" --from gfm --pdf-engine=xelatex --toc \
    -V geometry:margin=2cm \
    -V mainfont="DejaVu Sans" -V monofont="DejaVu Sans Mono" -V fontsize=10pt \
    --metadata title="Engineering Playbook" \
    --metadata subtitle="Version ${VERSION} — generated ${DATE}" \
    -o "$OUT/engineering-playbook.pdf"
  echo "Wrote $OUT/engineering-playbook.pdf"
fi