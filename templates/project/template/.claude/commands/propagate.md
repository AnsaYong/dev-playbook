---
description: Walk the change propagation map for the current changes and report what is still stale
argument-hint: "[base branch, default main]"
---

Check the current work against the "Change propagation map" in `CLAUDE.md`.

1. List what changed: `git diff --stat $ARGUMENTS` (use `main` if no argument is given), plus
   `git status --short` for uncommitted files.
2. For each changed file, find the rows of the map it matches. A file can match several rows.
3. For each matched row, list every file or check the row requires. Mark each one:
   **touched** (it is in the diff), **checked** (not in the diff, and you read it and it is still
   true), or **stale** (neither).
4. Print one table: row, required update, status, evidence (the file and line, or the command).
5. Run `make lint` and `make test` if the diff touches code, and report the result as it is.

Then fix every **stale** item that needs no decision (a doc line, a test, a type, an `.env.example`
entry) in the same change. Ask before anything that needs a choice. If a change matches no row but
has consumers, say so: the map is missing a row, and proposing it is part of the job.

End with one completion status from `CLAUDE.md`.
