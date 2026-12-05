#!/usr/bin/env python3
"""Fail if a Markdown file uses an abbreviation that GLOSSARY.md does not define.

Only prose is checked: code blocks and `inline code` are skipped. An abbreviation is a word
in capitals and digits (RLS, E2E, S3), with an optional plural "s". Mixed-case ones such as
SaaS or vCPU are not detected.
"""

import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GLOSSARY = ROOT / "GLOSSARY.md"

# Capitalised words that are not abbreviations: emphasis, file names and placeholders.
# Add to this list only if the word has no expansion; otherwise add it to GLOSSARY.md.
NOT_ABBREVIATIONS = {
    "ACCESS", "DEPENDENCIES", "README", "RISKS",  # file names
    "CRITICAL",  # scanner severity level
    "NOT",  # emphasis
    "NNNN", "XXXX",  # ADR number placeholders
}  # fmt: skip

ABBREVIATION = re.compile(r"(?<![\w$.])([A-Z][A-Z0-9]*[A-Z0-9])s?(?!\w)")
NOT_PROSE = [
    re.compile(r"^\s*(```|~~~).*?^\s*\1", re.MULTILINE | re.DOTALL),  # code blocks
    re.compile(r"`[^`\n]*`"),  # inline code
    re.compile(r"<!--.*?-->", re.DOTALL),  # comments
    re.compile(r"\{[{%].*?[%}]\}", re.DOTALL),  # template tags
    re.compile(r"\]\([^)]*\)"),  # link targets
    re.compile(r"https?://\S+"),
]


def defined_terms():
    """Every abbreviation in the first column of the glossary tables."""
    terms = set()
    for line in GLOSSARY.read_text(encoding="utf-8").splitlines():
        if line.startswith("|"):
            terms.update(ABBREVIATION.findall(line.split("|")[1]))
    return terms


def pages():
    """Markdown files, including template ones, that git does not ignore."""
    listed = subprocess.run(
        ["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard",
         "--", "*.md", "*.md.jinja"],
        cwd=ROOT, check=True, capture_output=True, text=True,
    ).stdout  # fmt: skip
    return [ROOT / name for name in listed.split("\0") if name and (ROOT / name).exists()]


def undefined():
    """Map each undefined abbreviation to the places that use it."""
    known = defined_terms() | NOT_ABBREVIATIONS
    found = {}
    for page in pages():
        if page == GLOSSARY:
            continue
        text = page.read_text(encoding="utf-8")
        for pattern in NOT_PROSE:
            # Keep the line breaks, so reported line numbers stay right.
            text = pattern.sub(lambda m: "\n" * m.group().count("\n"), text)
        for number, line in enumerate(text.splitlines(), 1):
            for term in ABBREVIATION.findall(line):
                if term not in known and not term.isdigit():
                    found.setdefault(term, []).append(f"{page.relative_to(ROOT)}:{number}")
    return found


def main():
    found = undefined()
    for term, places in sorted(found.items()):
        more = f" (+{len(places) - 3} more)" if len(places) > 3 else ""
        print(f"{term}: not in GLOSSARY.md: {', '.join(places[:3])}{more}")
    if not found:
        print("all abbreviations are in the glossary")
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
