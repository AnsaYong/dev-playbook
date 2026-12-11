# Stages

The playbook's actual guidance, one file per step of a project's life, from first idea to
handover. This is where the "what do I do by default, and why" lives. The other folders
(`adr/`, `registers/`, `templates/`, `scripts/`) support these files.

## How to use it

- **Starting a project:** read `00` first (its rules win any conflict), then go in order.
- **Mid-project:** jump to the stage you are in, do its checklist.
- **Working with an AI agent:** `13` applies from stage 03 onward, whatever stage you are in.
- **Something went wrong:** find the stage that should have prevented it and change that
  file in the same commit as the incident log entry.

## The files

| File | Covers |
|---|---|
| `00-principles.md` | The rules that win any conflict |
| `01-discovery-requirements.md` | The brief, success metric, data sensitivity, hosting constraints |
| `02-architecture-design.md` | The default architecture and when to deviate; choosing the backend framework |
| `03-environment-setup.md` | The development environment and `make` as the one entry point |
| `04-development-standards.md` | Code, API and migration rules |
| `05-testing.md` | Test layers, accessibility and load tests |
| `06-ci-cd.md` | CI, releases, the pull-based deploy and rollback |
| `07-deployment-infrastructure.md` | The server baseline, sizing, network and certificates |
| `08-security.md` | Authentication, permissions, secrets, personal data |
| `09-observability.md` | Logging, metrics, alerts, uptime checks |
| `10-backup-dr.md` | Backups, restore tests, disaster recovery |
| `11-operations-incidents.md` | Support, severities, incidents, postmortems |
| `12-maintenance-handover.md` | Dependency upkeep, handover pack, end of life |
| `13-ai-assisted-engineering.md` | Working with an AI agent: instructions, permissions, review |

## What each file contains

Every stage opens with a one-line **Goal**, then its defaults and rules, then a
**Checklist** to tick off. Some add a short **Tools** list. Stage-specific extras (the DR
runbook in `10`, the handover pack in `12`) sit under their own headings.

## Where related things live

| If a stage mentions... | Look in |
|---|---|
| A tool or version | `../registers/tool-inventory.md` |
| Why a default was chosen | `../adr/` |
| The pre-go-live checklist, collected | `../registers/project-readiness.md` |
| Config that already implements the default | `../templates/project/` |

Stage numbers are referenced elsewhere (e.g. "(08)" in the readiness checklist), so do not
renumber files.
