---
description: Record an approach that was tried or ruled out, so it is not proposed again
argument-hint: "<the approach, in a few words>"
---

Add `$ARGUMENTS` to the "Retired approaches" table in `CLAUDE.md`. A retired entry is worth only as
much as its evidence, so do not guess.

1. Ask the user for anything you do not already know: why it was retired, what evidence
   shows that (a measurement, an incident, a file, a commit, an ADR), and what would have to be
   true to reopen it. If the answer to the last one is "nothing", write "never".
2. Add one row: date (YYYY-MM), approach, why, reopen condition. Keep each cell to one sentence;
   link the evidence by path (an ADR in `docs/adr/`, a report in `.claude/reports/`).
3. If the decision shapes the design, also write an ADR in `docs/adr/`, in the shape of
   `docs/adr/0001-record-architecture-decisions.md`, and link it in the row.
4. Search the code, docs and `.claude/` for the approach and list anything that still assumes it.
5. Run `make check-agent`.

Never retire something on a hunch. If there is no evidence yet, say what to measure first.
