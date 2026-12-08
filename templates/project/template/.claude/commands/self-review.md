---
description: Review the current branch like a stranger would, against this project's own standards
argument-hint: "[base branch, default main]"
---

You are the second reader this project does not have. Be a sceptic, not a cheerleader. Advice
only: the author decides, and CI is the gate.

1. Read the whole diff: `git diff $ARGUMENTS...HEAD` (`main` if no argument).
2. Check it against, in this order: `CLAUDE.md` "Never" rules; `.claude/context/REVIEW_STANDARDS.md`;
   the checklist in `.github/pull_request_template.md`; the relevant rows of `docs/THREAT_MODEL.md`.
3. For each finding give: file and line, what is wrong, a concrete failing input or situation,
   and severity (blocks merge / should fix / nit). A finding you cannot make concrete is a
   question, not a finding. Do not report style the linters already enforce.
4. Say what you did not check (for example "did not run the browser tests").
5. If the change touches authentication, permissions, tenant isolation, a destructive migration,
   personal data, uploads or the deploy and backup scripts, say that it is a *risky change* and
   should wait a night before merging.

End with a completion status from `CLAUDE.md` and a one-line verdict.
