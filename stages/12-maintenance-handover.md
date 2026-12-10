# 12 — Maintenance & handover

**Goal:** the system outlives my attention span, and someone else can take it over.

## Maintenance defaults

- Dependabot PRs merged weekly in a batch; majors get their own branch and test pass.
- Django: stay on an LTS or a supported release; plan upgrades when a version has < 6 months support left.
- FastAPI: pre-1.0, so read the release notes on every upgrade and keep SQLAlchemy and Alembic in step.
- PostgreSQL: major upgrade every ~2 years via dump/restore on staging first.
- Track tech debt as GitHub Issues labelled `debt`; spend ~10–20 % of each cycle on it.
- Delete unused features and code; less surface means less maintenance.

## End-of-life planning

Every project's README states: who owns it, support status (active / maintenance / frozen),
and what happens to the data if it's shut down (export format, retention, deletion). The
retention periods are in `docs/PRIVACY.md`; shutting down means deleting everything it lists,
backups included, and telling the client when that is done.

## Handover pack (for client, employer, or successor)

| Item | Location |
|---|---|
| Architecture overview | `docs/ARCHITECTURE.md` |
| Runbook (deploy, rollback, restore, restart, logs) | `docs/RUNBOOK.md` and the folder `runbook/` (server setup, layout, certificates, troubleshooting) |
| ADRs | `docs/adr/` |
| Credentials | transferred via password manager share, then rotated |
| Access list (servers, GitHub, registries, DNS, Keycloak admin, Grafana) | `docs/ACCESS.md` (no secrets) |
| Open issues and known risks | GitHub Issues + `docs/RISKS.md` |
| Licences and third-party costs | `docs/DEPENDENCIES.md`, and the latest `sbom/` from CI |
| Privacy: data kept, retention, request log | `docs/PRIVACY.md` |
| Support terms and user documentation | `docs/SUPPORT.md` |
| Walkthrough session | recorded video, 60 min |

## Ownership note (for employer-built systems)

Keep employer IP and independent-venture IP in separate GitHub orgs/accounts. The playbook
and template are generic and mine; project code belongs to whoever the contract says.
Don't copy employer project code into the template.

## Checklist (handover)

- [ ] Successor deployed to staging using only the runbook
- [ ] All credentials transferred and then rotated
- [ ] My personal accounts removed from servers and services
- [ ] Data export path documented and tested
