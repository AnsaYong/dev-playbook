#!/usr/bin/env python3
"""Fail if a relative link in a Markdown file points nowhere."""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SKIP = {".git", ".venv", "personal", "node_modules", "dist", "template"}
LINK = re.compile(r"\[[^\]]*\]\(([^)\s]+)\)")

broken = []
for page in ROOT.rglob("*.md"):
    if SKIP & set(page.relative_to(ROOT).parts[:-1]):
        continue
    for target in LINK.findall(page.read_text(encoding="utf-8")):
        path = target.split("#")[0]
        if not path or re.match(r"[a-z]+:", path):
            continue
        if not (page.parent / path).exists():
            broken.append(f"{page.relative_to(ROOT)}: {target}")

print("\n".join(broken) or "all links resolve")
sys.exit(1 if broken else 0)
