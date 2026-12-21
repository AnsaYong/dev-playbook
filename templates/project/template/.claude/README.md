# `.claude/`: how an AI agent works in this project

Everything here is read by Claude Code (or a similar agent) and is versioned with the code, so
the rules change in pull requests like any other file. The rules themselves are in `CLAUDE.md` at
the repository root; this folder holds what does not belong in that file. `make check-agent`
fails when a file or `make` target named here no longer exists.

Note that `.claude/context/` is not loaded automatically. Only `CLAUDE.md` and the Markdown files in
`.claude/rules/` are. To load a context file at the start of every session, import it from
`CLAUDE.md` with `@`. For example:

```text
## Always-on context
@.claude/context/founder-profile.md
```

| Path | Role | When to add to it |
|---|---|---|
| `settings.json` | Permissions for the agent in this repository: what it may never do (read `.env` or backups, force-push, `rm -rf`, `docker compose down -v`) and what it must ask before (push, tag, deploy, rollback, privacy purge). Shared with everyone who clones the repo. | A new command is dangerous or irreversible. Personal preferences go in `.claude/settings.local.json`, which is not committed. |
| `rules/` | Rule files the agent loads automatically, one topic per file (for example testing or security). A file can be limited to matching paths so it loads only when the agent works on them. Empty until needed. | `CLAUDE.md` is near its 200-line limit, or a rule applies only to one part of the code. |
| `context/` | Reference the agent reads on demand, not at the start of every session: `context/REVIEW_STANDARDS.md` says what "good" means for review, audit and hardening. | A long standard that would make `CLAUDE.md` too long. Keep `CLAUDE.md` under 200 lines. |
| `commands/` | Slash commands you type (`/self-review`, `/propagate`, `/audit-readiness`, `/retire`): a saved prompt for a task you repeat. One Markdown file per command; the file name is the command. | You find yourself pasting the same instructions twice. |
| `skills/` | Skills: a folder per skill holding a skill file, loaded by the agent when its description matches the task, and able to carry scripts and templates beside it. Empty until needed. | A repeatable procedure is longer than a command (several steps, helper files), and the agent should start it by itself. |
| `agents/` | Subagents: one Markdown file each, with its own instructions, tools and model, for a delegated job that should not fill the main conversation (for example a read-only reviewer). Empty until needed. | A job benefits from a separate context or from fewer permissions than the main agent has. |
| `reports/` | Where commands write their output (audit and review reports). The folder is kept; its contents are yours to commit or delete. Not checked by `make check-agent`. | Never by hand. |

Choosing between them: a **rule** the agent must always follow goes in `CLAUDE.md`, or in a file in `rules/` once `CLAUDE.md` is too long; a **permission**
goes in `settings.json`; a prompt **you** start is a command; a procedure the **agent** starts by
itself is a skill; a job that needs its **own context or tools** is a subagent.
