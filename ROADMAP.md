# Roadmap: covering the whole software engineering workflow

From the audit of 2026-12-04. Audience: a **solo operator**. Tick items as they land, and
delete this file once everything is either done or consciously dropped.

**Rules for every item:** put new topics into the existing stage files (do not renumber
them), put templates under `registers/`, and only add something if it also changes a
checklist, the project template or an ADR.

## Progress

| Phase | Theme | Done when | Status |
|---|---|---|---|
| 0 | Safety: tenant isolation | The app's database role cannot read across tenants | **Done** (verified locally) |
| 1 | Proof: the template is tested | Every template variant renders, boots, tests, backs up and restores in CI | All 8 variants pass locally; **not yet run in CI** |
| 2 | Close promises | Every readiness item can be ticked on a generated project | Not started |
| 3 | Operate and learn | One practice incident run end to end | Not started |
| 4 | Build well | Each topic is in a stage file with a checklist | Not started |
| 5 | Product and upkeep | Tried on one real project | Not started |

Last updated: 2026-12-04. An item is ticked only once it is verified on every variant it
applies to. "Built" means the code exists but that verification is not finished.

## Phase 0: Safety

Finding: generated projects connect to Postgres as the superuser created by the Postgres
image. Superusers bypass row-level security (RLS), so tenant isolation is not enforced.
The tests passed because they switch to a restricted role the app never uses.

- [x] Separate database roles: owner/migrator (DDL), app (no superuser, no BYPASSRLS), backup (read-only)
- [x] Migrations run as the migrator, the app runs as the app role (dev, deploy; project CI still runs as superuser for tests)
      (`make dev`, `make test` and `make lint` run on both backends)
- [x] Test and production check that fail if the app's real connection can bypass RLS

## Phase 1: Proof

- [ ] Playbook CI that renders each variant (backend x multi-tenant x Keycloak)
      (built: `.github/workflows/template.yml`; never run on GitHub)
- [x] Lint and test each rendered backend against PostgreSQL 16 (all 8, locally)
- [x] Boot the Compose stack and check `/health/ready` (all 8, locally)
- [x] Run backup and restore test against the booted stack (all 8, locally)
- [x] Run the cross-tenant check against the booted stack (all 8, locally)
- [x] `deploy.sh`: first release, migration, rollback, automatic rollback (Django and FastAPI,
      multi-tenant, locally)
- [x] Metrics exporter uses a statistics-only database role (Django and FastAPI, locally)
- [x] Link check for the Markdown files (`scripts/check-links.py`, passes locally)

## Phase 2: Close promises

For each: build it, or remove the claim.

- [ ] Audit log (stage 08, readiness C)
- [ ] ESLint and Prettier in hooks and CI (stages 04, 06)
- [ ] Playwright smoke test and Testing Library (stage 05, readiness B)
- [ ] `seed_demo` command (stage 03)
- [ ] Certificate expiry alert and cAdvisor (stage 09)
- [ ] Grafana dashboard provisioned from code (stage 09)
- [ ] TLS with automated renewal (stage 07)
- [ ] Release workflow refuses a tag without green CI (stage 06)
- [ ] `BRIEF.md`, `ACCESS.md`, `RISKS.md`, `DEPENDENCIES.md` in the template (stages 01, 12)
- [ ] git-cliff changelog configuration (stage 04)
- [ ] Committed `package-lock.json` and kept dependency volume: `make dev` reinstalls on every start
- [ ] Faster automatic rollback: a crashing release takes about 4 minutes, mostly the 180 s
      startup grace in the Dockerfiles

## Phase 3: Operate and learn

| Done | Topic | Suggested default | Alternatives | Stage |
|---|---|---|---|---|
| [ ] | Postmortem | Template in `registers/postmortems/` for Sev 1-2; actions as GitHub Issues with due dates | Longer incident log entry; hosted incident tool | 11 |
| [ ] | Security incident response | Breach runbook including POPIA notification; patch deadlines by severity | Outsourced response retainer | 08, 11 |
| [ ] | Release management | Release checklist, release notes, client notice | Feature flags; blue-green deploys | 06 |
| [ ] | Reliability targets | One or two service level objectives with an error budget | Keep only the 99.5% availability target | 00, 09 |

## Phase 4: Build well

| Done | Topic | Suggested default | Alternatives | Stage |
|---|---|---|---|---|
| [ ] | Planning and estimation | Milestones, appetite per feature, Definition of Ready and Done | Scrum sprints; Kanban with work limits | 01 |
| [ ] | UX and accessibility | Wireframes before build; WCAG 2.2 AA, checked with axe | Figma; Lighthouse only | 01, 05 |
| [ ] | Threat modelling | One-page STRIDE at design time | OWASP Threat Dragon; abuse-case stories | 02, 08 |
| [ ] | Code review when solo | PR self-review plus automated review | Peer swap; paid review for risky changes | 04 |
| [ ] | API lifecycle | Versioning and deprecation policy; schema diff in CI | Schemathesis; Pact contract tests | 04, 05 |
| [ ] | Performance and capacity | Latency budget; k6 before go-live | Locust; production monitoring only | 05, 09 |

## Phase 5: Product and upkeep

| Done | Topic | Suggested default | Alternatives | Stage |
|---|---|---|---|---|
| [ ] | Privacy | Retention schedule; data access and deletion requests | Legal review per client | 01, 08 |
| [ ] | Support and feedback | Intake channel, triage rhythm, user documentation | Help desk tool; shared mailbox | 11, 12 |
| [ ] | Supply chain | Software bill of materials and licence check | Trivy (already used); Syft | 06, 08 |
| [ ] | Managed stack | Finish or reject ADR-0007 on one real product | Stay with ADR-0004 only | 02, 07 |
