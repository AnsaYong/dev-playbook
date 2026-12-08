# dev-playbook — Project Agent

## Project context

A solo operator's engineering playbook: guidance in `stages/`, decisions in `adr/`, living lists in
`registers/`, and a Copier template in `templates/project/` that generates a project with all of it
built in. The playbook is only worth having if it matches what the template really does, so
every claim in a stage is backed by something the template tests (`scripts/test-template.sh`).
Explained for a project's own agent in `stages/13-ai-assisted-engineering.md`.

## Never

- Read, edit, commit or quote anything in `personal/` unless the user asks for that file by name. It
  is git-ignored and private. (`.claude/settings.json` asks before a read.)
- Commit, push, open or merge a pull request, or create issues on your own. The user runs those; give
  them the commands. Commit only when asked.
- Renumber a stage file (numbers are cited elsewhere), or edit an accepted ADR other than its Status
  line. To change a decision, write a new ADR that supersedes it.
- Tick a checklist item or call a phase done before its CI run has passed on every variant it covers.
- Write a claim into a stage that the template does not implement and test, unless it is labelled
  as guidance (for example the POPIA text is guidance, not legal advice).
- Use a capitalised abbreviation that is not in `GLOSSARY.md`; spell it out at first use.
- Copy client or employer code or domain content into the template (stage 12).
- Put a person's email, name or project name into a request to an outside service.

## Change propagation map

| If you changed… | You must also update… |
|---|---|
| A file in `templates/project/template/` | `scripts/test-template.sh` (the required-files list, and a step that proves the behaviour); then run it for at least one Django and one FastAPI variant before saying done |
| `templates/project/template/docs/READINESS.md` | `registers/project-readiness.md` (they must be identical; CI diffs them) |
| A stage's default or rule | its checklist; the matching row in `registers/project-readiness.md` and the template's `docs/READINESS.md`; the template file that implements it; `README.md` quick reference if a command changed |
| A tool or version | `registers/tool-inventory.md`; an ADR if it replaces a default |
| A new abbreviation | `GLOSSARY.md` (`python3 scripts/check-glossary.py`) |
| An ADR | `adr/README.md` index; the stage it justifies |
| A new stage file | `stages/README.md`, `README.md` (folder table and where it fits in the walkthrough) |
| The agent files in the template (`CLAUDE.md.jinja`, `.claude/`) | `scripts/check-claude-md.sh` still passes on all four rendered variants; stage 13 |
| An incident or near-miss | a postmortem or `registers/incident-log.md` entry, and the stage change in the same commit |

Always: `python3 scripts/check-links.py && python3 scripts/check-glossary.py`.

## Retired approaches: do not propose again without new evidence

| Approach | Why retired | Reopen only if |
|---|---|---|
| A separate template per backend framework | ~35 files would drift apart (ADR-0006) | the two backends stop sharing deploy, CI and monitoring |
| A spreadsheet tool inventory | not versioned, not reviewed with the change (`registers/tool-inventory.md`) | never |
| A dated roadmap file | it finished; what remains lives in `registers/open-items.md` | never; open items are the register |
| Negative test checks written as `! command` | `set -e` ignores them, so they pass vacuously; use `must_fail` | never |

## How to work

- Branch from an up-to-date `main`; one phase or topic per branch; Conventional Commits.
- Change the stage, the template and the test in the same commit; a stage change that changes
  nothing else probably does not belong in the playbook.
- Report what was run and what was not. CI is the proof; a local pass is not.
- When two reasonable defaults differ in cost to reverse, ask before choosing.

## Completion status

End every task with one of **DONE**, **DONE_WITH_CONCERNS**, **BLOCKED** or **NEEDS_CONTEXT**,
as defined in the template's `CLAUDE.md`. Partly done is not a status.
