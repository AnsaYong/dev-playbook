# Engineering Playbook

A single, opinionated guide to building, shipping and running a web application, plus a project template that puts that guide into practice from the first commit.

It covers the whole life of a project: requirements, architecture, development, testing, CI/CD, deployment, security, monitoring, backups, incident handling and handover.

The default stack is Django/DRF (or FastAPI for API-only and async-heavy services), React/Vite, PostgreSQL 16 (with row-level security for multi-tenancy), optional Keycloak, Nginx and Docker Compose on an Ubuntu VM, with Prometheus and Grafana for monitoring. Every default has a reason and a "deviate when" rule, so you can adopt it as is or knowingly change it.

This repo is **the single source of truth**. Word/PDF versions are generated from it (`scripts/build-docs.sh`) and never edited by hand.

## Who this is for

- **Someone starting a new project:** follow [Building a project from start to finish](#building-a-project-from-start-to-finish).
- **Someone joining or taking over a project built with it:** read `stages/00-principles.md`, then the project's own `docs/RUNBOOK.md` and `runbook/` folder, which are created inside that project's repo.
- **Someone adapting it:** fork the repo and change the stage files, ADRs and template. See [Keeping the playbook current](#keeping-the-playbook-current).

## How the repo is organised

The repo has two halves: **guidance** you read, and a **template** you generate a project from.

| Folder | What it holds | Use it when |
|---|---|---|
| [`stages/`](stages/) | 14 guidance files: one per lifecycle stage (00 to 12), plus 13 on working with an AI agent. Default choice, why, when to deviate, checklist | You are at that point in a project |
| [`templates/project/`](templates/project/) | A [Copier](https://copier.readthedocs.io) template that generates a ready-to-run project | Once, at project start |
| [`adr/`](adr/) | Architecture Decision Records: why each default was chosen | You want the reasoning, or want to change a default |
| [`registers/`](registers/) | Tool inventory, go-live checklist (project readiness), incident log, postmortems, retro template | Go-live, after incidents, at project end |
| [`resources/`](resources/) | Outside links: GitHub repositories and documentation worth reading. Guidance only, not tested | You want a worked example or a primary source |
| [`scripts/`](scripts/) | Template tests, link and glossary checks, and the Word/PDF build. [How and when to test](scripts/README.md) | You changed the playbook, or need an offline copy |

Each folder has its own README with more detail. Unfamiliar abbreviation? See the [Glossary](GLOSSARY.md).

## Where things happen

Commands in this README run in one of three places. Each step below says which.

| Label | Meaning |
|---|---|
| **Playbook repo** | Your clone of this repo. You read from it and run `copier` against it, but you do not build projects inside it. |
| **Project repo** | The new project generated from the template, in its own folder and its own Git repo. |
| **Server** | The Ubuntu VM that runs the project in production. |

## Building a project from start to finish

The order matters. Each step names the stage file that explains it in depth.

### 1. One-time setup on your machine

You need Git, Docker with the Compose plugin, `make`, and Python (for Copier).

```bash
# Playbook repo: get it once, keep it somewhere permanent
git clone <this-repo-url> ~/dev-playbook

# Install Copier
pipx install copier
```

### 2. Decide before you build (stages 00 to 02)

Read these first, in the playbook repo:

1. [`stages/00-principles.md`](stages/00-principles.md): the rules that win every conflict.
2. [`stages/01-discovery-requirements.md`](stages/01-discovery-requirements.md): agree the problem, success metric, data sensitivity, tenancy model and hosting constraints.
3. [`stages/02-architecture-design.md`](stages/02-architecture-design.md): confirm the default architecture fits. If not, write an ADR for each deviation (see [`adr/`](adr/)).

Three answers from this step feed straight into the next one:

- Which **backend framework**: Django (the default) or FastAPI? The criteria are in [`stages/02-architecture-design.md`](stages/02-architecture-design.md#choosing-the-backend-framework).
- Is the system **multi-tenant** (several clients' data in one database)?
- Do you need **Keycloak** (login for external users)?

### 3. Generate the project (stage 03)

Run from anywhere. Point Copier at the template in your playbook clone and give it a new folder **outside** the playbook repo:

```bash
copier copy --trust ~/dev-playbook/templates/project ~/code/my-new-project
```

Copier asks for the project name, slug, description, author, GitHub owner, production domain, the backend framework, and the two yes/no questions above. It then creates a complete project: Django or FastAPI backend, React frontend, Compose files, Nginx, monitoring, backup and deploy scripts, CI workflows, and starter docs.

### 4. First run (project repo, stage 03)

```bash
cd ~/code/my-new-project
cp .env.example .env     # then replace every CHANGE_ME value (four database passwords)
git init && git add -A && git commit -m "chore: scaffold from dev-playbook"
make dev                 # app up with hot reload; in another terminal: make test
```

`make help` lists every command. `make` is the single entry point for all routine tasks.

### 5. Put it on GitHub and turn on the safety nets (stages 04 and 06)

In the project repo, push to a new GitHub repository, then:

- Enable branch protection on `main` and require CI to pass before merge.
- Install the commit hooks: `pre-commit install` (runs ruff, prettier and the gitleaks secret scan).
- Check that Dependabot is active (the template already configures it).

Day-to-day coding rules are in [`stages/04-development-standards.md`](stages/04-development-standards.md).

### 6. Build the product (stages 01, 02, 04, 05)

Work in the project repo:

- Write the brief as `docs/BRIEF.md`, and keep user stories as GitHub Issues.
- Fill in `docs/ARCHITECTURE.md`. Record any new significant decision as an ADR in the
  project's `docs/adr/`.
- Write tests as you go. The layers and the non-negotiable tests are in
  [`stages/05-testing.md`](stages/05-testing.md).
- Run `make lint` and `make test` before every push. CI runs the same checks.
- Fill in `CLAUDE.md` (the `FILL:` lines) so an AI agent starts every session with this
  project's rules, and keep it true with `make check-agent`. See
  [`stages/13-ai-assisted-engineering.md`](stages/13-ai-assisted-engineering.md).

### 7. Prepare the server (stage 07)

On the **server**, bring the VM up to the host baseline in [`stages/07-deployment-infrastructure.md`](stages/07-deployment-infrastructure.md): sizing, SSH hardening, firewall, automatic security updates, Docker. Then:

- Clone the project repo to `/opt/<project-slug>`.
- Create `.env` there with real production secrets, `chmod 600`. Never commit it.
- The project's `runbook/` folder has the details: `runbook/host-setup.sh --check` and `runbook/firewall.sh` bring a fresh server to the baseline, and the standard folders are in `runbook/02-filesystem-layout.md`.
- Add the two cron entries for backups and restore tests from the project's `docs/RUNBOOK.md`.
- Fill in the Facts table in `docs/RUNBOOK.md`: host, contacts, vault name.

### 8. Release and deploy (stage 06)

Deploys are pull-based and identical every time.

1. **Project repo:** merge to `main` with CI green, then tag a version and push the tag:

   ```bash
   git tag v1.0.0 && git push origin v1.0.0
   ```

   The Release workflow builds the images and pushes them to GitHub Container Registry.

2. **Server**, inside `/opt/<project-slug>`:

   ```bash
   make deploy TAG=v1.0.0
   ```

   This backs up, pulls the images, runs migrations, starts the new version, checks health and runs `make verify`. If a check fails it rolls back by itself. `make rollback` returns to the previous version by hand. A server that cannot reach the registry deploys from a file instead (`runbook/08-variations.md`).

### 9. Monitoring, security and backups (stages 08, 09, 10)

Before real users arrive:

- Start the monitoring stack on the server with `make monitoring`, and set up an **external** uptime check that alerts your phone ([`stages/09-observability.md`](stages/09-observability.md)).
- Complete the security checklist in [`stages/08-security.md`](stages/08-security.md).
- Confirm encrypted off-site backups work and that `make restore-test` passes ([`stages/10-backup-dr.md`](stages/10-backup-dr.md)). Do one disaster-recovery drill and record the time it took.

### 10. Go-live check

The generated project already contains the checklist at `docs/READINESS.md`, an exact copy of [`registers/project-readiness.md`](registers/project-readiness.md). Work through it in the project repo. **A system is not live for an external client until every item in sections A to D is ticked or has a written, dated exception.**

### 11. Operate (stage 11)

Follow the runbook in the project's `docs/RUNBOOK.md` and [`stages/11-operations-incidents.md`](stages/11-operations-incidents.md):

- Merge Dependabot PRs weekly, and keep the scheduled backups and restore tests green.
- On an incident, handle it. For Severity 1 or 2 write a [postmortem](registers/postmortems/TEMPLATE.md) in the playbook repo within 3 working days, with each action as a GitHub Issue; for Severity 3 or a near-miss add a line to [`registers/incident-log.md`](registers/incident-log.md). Fix the stage file that should have prevented it. A suspected breach follows the security steps in stage 11, including POPIA notification.
- Release with the checklist in `docs/RELEASING.md`, and run `scripts/drill-incident.sh` once a year to prove the alerts and recovery steps still work.

### 12. Hand over or retire (stage 12)

Follow [`stages/12-maintenance-handover.md`](stages/12-maintenance-handover.md): complete the handover pack, have a successor redeploy from the runbook, rotate credentials, and agree the data export and deletion terms. At the end of the project or a major release, run [`registers/retro-template.md`](registers/retro-template.md) and turn each lesson into a commit in the playbook repo.

## Quick reference

| I want to... | Do this | Where |
|---|---|---|
| Start a project | `copier copy --trust <playbook>/templates/project <new-folder>` | anywhere |
| Run it locally | `make dev` | project repo |
| Test / lint | `make test` / `make lint` | project repo |
| Browser, accessibility and load tests | `make e2e` / `make loadtest` | project repo |
| Check a branch for breaking API changes | `make api-diff BASE=origin/main` | project repo |
| After changing an API, update the frontend's types | `make api-types`, then fix what `make lint` reports | project repo |
| Bill of materials and library licence check | `make sbom` | project repo |
| Check the agent's instructions still match the repo | `make check-agent` (`ARGS=--final` before go-live) | project repo |
| Export, erase or purge a person's audit rows | `scripts/privacy.sh` (see `docs/PRIVACY.md`) | project server |
| Release | `git tag vX.Y.Z && git push origin vX.Y.Z` | project repo |
| Deploy / roll back | `make deploy TAG=vX.Y.Z` / `make rollback` | server |
| Take a backup / test a restore | `make backup` / `make restore-test` | server |
| Is the deployment working? Collect evidence when it is not | `make verify` / `make diagnose` | server |
| Check or set up a server's baseline and firewall | `sudo runbook/host-setup.sh --check`, `ADMIN_RANGE=… sudo -E runbook/firewall.sh --dry-run` | server |
| Pull in newer playbook defaults | `copier update` | project repo (clean Git state) |
| Build the Word/PDF edition | `scripts/build-docs.sh` (needs `pandoc`) | playbook repo |

## Keeping the playbook current

The playbook only helps if it matches what you really do. Updates are event-driven, not calendar-driven:

| Trigger | Action |
|---|---|
| Incident or near-miss | Postmortem (Sev 1-2) or incident-log line (Sev 3, near-miss); change the relevant stage file in the same commit |
| Project ends or major release | Run `registers/retro-template.md`; turn each "change" into a commit here |
| Adopt, replace or drop a tool | Write an ADR; update `registers/tool-inventory.md` and the template |
| Once a year (January) | Review the tool inventory: drop anything unused, check versions and licence/cost |
| A stage file disagrees with what you actually do | Either change the file or change what you do. Never leave the gap |

**Rule of thumb:** if a playbook change does not also change the template, a checklist or an ADR, it probably doesn't matter enough to write down.

When the template changes, existing projects pick it up with `copier update`, run from the project repo after committing the playbook change.

## What deliberately is *not* here

- Catalogues of tools you might use someday. Only current defaults go in.
- Tutorials. Link to upstream docs instead.
- Project-specific details. Those live in each project's own `docs/`.
