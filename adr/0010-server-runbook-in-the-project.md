# ADR-0010: A server runbook inside every project, with a standard layout for files and logs

- **Date:** 2026-12-10
- **Status:** Accepted
- **Applies to:** every deployed project. A throwaway prototype that is never deployed does not need it.

## Context

The template already deploys, backs up, monitors and rolls back. What it did not hold was the
knowledge around the host: how the server is prepared, which folder is for what, where logs go,
how a certificate from someone else is installed, and what to type when it breaks. That knowledge
lived in one deployment's private notes, and in `docs/RUNBOOK.md`, which is one page by design.

Two concrete gaps showed it:

1. **No standard for where things live.** A deployment made without one scattered logs, backups and
   scripts, and none of it could be found by someone who had not built it.
2. **A real bug in the default.** The cron examples wrote to `/var/log/<project>-backup.log`. A job
   that runs as the deploy user cannot create a file directly in `/var/log`, so the redirect fails
   and the log never exists; and nothing rotated the file even where it could be written.

## Decision

1. **`runbook/` is part of the template.** It renders to `<project>/runbook/`, next to `docs/` and
   `scripts/`. Handing a project over means handing over this folder: it travels with the code,
   so it is read, changed and reviewed with the code.
2. **`docs/RUNBOOK.md` stays the one-page entry point**: facts, symptoms and actions, incidents,
   disaster recovery. It links into `runbook/` for detail. Nothing is written twice.
3. **One layout, following the Linux Filesystem Hierarchy Standard**: code in `/opt/<project>`,
   backups in `/var/backups/<project>`, host-written logs in `/var/log/<project>/`, and system
   settings under `/etc`. It is in `runbook/02-filesystem-layout.md`, which is the single place to
   change it.
4. **Logs:** the application writes to standard output and Docker keeps and rotates it (as before).
   Only files the host writes itself (the cron jobs' output) go to `/var/log/<project>/`, with a
   logrotate rule shipped in `runbook/logrotate/`.
5. **Scheduling stays cron**, as the template already does and tests. A systemd timer is an
   acceptable local choice if it is written down; it is not the default.
6. **Scripts stay where they are.** `scripts/deploy.sh`, `backup.sh` and the others call the
   project's compose files and `.env`, and `make`, CI and the tests call them. Moving them out of the
   project would break all of that. What `runbook/` adds is host-level material.
7. **Status is stated.** What `scripts/` and `make` run is tested. Server-level steps are marked as
   guidance until a disaster-recovery drill on a real server exercises them.

## Alternatives considered

- **A runbook folder in the playbook only** (outside `template/`). Copier renders one folder
  (`_subdirectory: template`), so the project would not get it, and a successor would not find it in
  the repository they were given.
- **Move deploy and backup scripts into the runbook folder.** They are coupled to the project and
  called from 15 places; the move buys nothing the folder does not already give by documenting them.
- **Log to files inside the containers, or to the journal.** Both are valid, but files inside a
  container disappear with it and need a second rotation rule, and the journal driver changes how
  `docker compose logs` works. The default needs neither.
- **systemd timers instead of cron.** They catch up after downtime and log to the journal, which is
  better. But the template's backup and restore-test jobs, the readiness checks and the tests are
  built on cron, so changing it is a separate decision with its own cost.

## Consequences

- New projects start with a complete server guide; the facts that are specific to one server stay in
  `docs/RUNBOOK.md`.
- `make check-agent` also reads `runbook/`: a `make` target or file named there that does not exist
  fails CI, so the guide cannot quietly rot.
- The default cron lines changed, so servers that followed the old lines have a log file that was
  never written. `runbook/09-existing-server.md` is how to move an existing server over.
- The host scripts (`host-setup`, `firewall`, `verify`, `diagnose`) are planned next; until they
  exist, the same steps are commands in the guides. See `registers/open-items.md`.
