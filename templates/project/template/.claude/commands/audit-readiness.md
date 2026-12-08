---
description: Check every item of the project's readiness checklist against the repository and write the evidence down
---

Audit this project against `docs/READINESS.md`. The goal is evidence, not reassurance: an item is
ticked only if you can point at the file, command output or CI run that proves it.

For each unticked item in sections A to E:

1. Find the proof (a file, a test, a CI job, a command you ran). Run cheap commands yourself
   (`make check-agent`, `make lint`, `make test`, `make sbom`); say which you did not run.
2. Mark it **proven**, **partly** (say what is missing), **not done**, or **cannot tell** (say who
   or what would know, for example a server check or a client agreement).
3. Never tick a box in `docs/READINESS.md` yourself. Report; the owner ticks.

Write the result to `.claude/reports/readiness-YYYY-MM-DD.md` as a table (item, section, status,
evidence), then a short list of the three items that most block go-live. End with a completion
status from `CLAUDE.md`.
