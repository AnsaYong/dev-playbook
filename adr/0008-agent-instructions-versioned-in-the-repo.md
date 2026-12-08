# ADR-0008: Agent instructions are versioned in the project repo and checked in CI

- **Date:** 2026-12-08
- **Status:** Accepted
- **Applies to:** all projects (a throwaway prototype under two weeks may keep a ten-line file)

## Context

I build with an AI coding agent on most projects. An agent starts every session knowing nothing
about the project's rules: the order a pipeline must run in, what must never be done, which files
change together, which approaches were already tried and dropped. Where those rules lived until
now was my head and a few hand-written `CLAUDE.md` files that differed from project to project
(the two most developed ones are the model for what follows). The pattern in those files
guards against three failures, and a template should carry it:

- An agent re-proposes an approach that was already ruled out, because nothing records that it was.
- A change in one place leaves a stale contract in another, because "what else must change" lives in
  memory, not in a list.
- Written rules go stale like documentation. A rule that names a file or command that no longer
  exists is followed anyway, and nobody notices until it misleads.

## Decision

Every project generated from the template gets its agent instructions as versioned files, built
from the pattern that held up across my existing projects:

1. **`CLAUDE.md`** at the repo root, under 200 lines, with fixed sections: project context, order
   of work that must not be reordered, "Never" rules (each saying where it is enforced), a **change
   propagation map**, a **retired approaches** table (what, why, evidence, what would reopen it),
   deterministic-versus-judgement work, a completion status and a safety section.
2. **`.claude/settings.json`**, committed: deny rules for secrets and destructive commands, and
   an ask rule for pushing, tagging and deploying. This is enforcement; the markdown is only
   instruction. `settings.local.json` stays out of git.
3. **`.claude/commands/`**: `/propagate`, `/self-review`, `/retire`, `/audit-readiness`.
   **`.claude/context/REVIEW_STANDARDS.md`**: what good means here, read on demand, not at start.
4. **`scripts/check-claude-md.sh`** (`make check-agent`), run in CI: every `make` target and file
   the instructions name must exist, the required sections must be there, and `--final` fails
   until every `FILL:` marker is replaced. No AI is involved in the check.

The stack's own rules come pre-filled (tenant isolation, the audit table, migrations, pinned
images, API compatibility), taken from the playbook's stages. The project-specific parts are
marked `FILL:`. The playbook repo has its own `CLAUDE.md` too. Stage 13 explains the practice.

## Alternatives considered

| Option | Why not |
|---|---|
| Keep writing each `CLAUDE.md` by hand | It is what I had: inconsistent, and each one re-learned the same lessons |
| One global `~/.claude/CLAUDE.md` only | Not versioned with the project, invisible to a collaborator, and cannot name a project's files |
| A long prompt library outside the repo | Drifts from the code, and nothing checks it |
| Rely on the agent reading the README and stages | Too long to read every session; the rules that matter are buried |
| Only markdown, no settings file | Instructions are advice; a model can still run a destructive command. Deny rules are the only part that is enforced |
| Check the instructions with an AI reviewer | Costs money, is not deterministic, and cannot be a CI gate |

## Consequences

- **Good:** each session starts from the project's actual rules; the same lessons are not paid for
  twice; a rule that nothing enforces becomes visible; the history of `CLAUDE.md` shows how the
  project's rules changed and why.
- **Bad / costs:** another file to keep true (the check catches dangling references, not wrong
  advice); the pre-filled rules need adapting; the settings are specific to Claude Code, so another
  agent needs its own file (a symlink to the same `CLAUDE.md` is enough for most).
- **Revisit when:** the tool I use changes its instruction-file format; the check keeps failing on
  false positives; or a project shows that 200 lines is not enough.

---
Rules: ADRs are never edited after acceptance except to change Status. To change a decision,
write a new ADR that supersedes this one.
