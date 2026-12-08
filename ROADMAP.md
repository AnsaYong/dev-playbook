# Roadmap: covering the whole software engineering workflow

From the audit of 2026-12-04. Audience: a **solo operator**. Tick items as they land, and
delete this file once everything is either done or consciously dropped.

**Rules for every item:** put new topics into the existing stage files (do not renumber
them), put templates under `registers/`, and only add something if it also changes a
checklist, the project template or an ADR.

## Progress

| Phase | Theme | Done when | Status |
|---|---|---|---|
| 0 | Safety: tenant isolation | The app's database role cannot read across tenants | **Done** |
| 1 | Proof: the template is tested | Every template variant renders, boots, tests, backs up and restores in CI | **Done**: all 8 variants pass in CI |
| 2 | Close promises | Every readiness item can be ticked on a generated project | **Done**: all 9 CI variants pass (certificate issuance and the release workflow itself are not exercised) |
| 3 | Operate and learn | One practice incident run end to end | **Done**: practice incident run once (see its postmortem); CI passed |
| 4 | Build well | Each topic is in a stage file with a checklist | **Done**: all 9 CI variants pass (the generated project's own `api` CI job is not exercised; only its commands are) |
| 5 | Product and upkeep | Tried on one real project | In progress: privacy, support and supply chain **done** (all 9 CI variants pass); managed stack and the real-project trial need a real product (yours) |

Last updated: 2026-12-08. An item is ticked only once it is verified on every variant it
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

- [x] Playbook CI that renders each variant (backend x multi-tenant x Keycloak)
- [x] Lint and test each rendered backend against PostgreSQL 16, through `make`
- [x] Boot the Compose stack and check `/health/ready`
- [x] Run backup and restore test against the booted stack
- [x] Run the cross-tenant check against the booted stack
- [x] `deploy.sh`: first release, migration, rollback, automatic rollback
- [x] Metrics exporter uses a statistics-only database role
- [x] Link check for the Markdown files (`scripts/check-links.py`)

All verified on every variant in GitHub Actions. What the test does not cover is listed in
[scripts/README.md](scripts/README.md).

## Phase 2: Close promises

For each: build it, or remove the claim. All items below are built, and the pull request's CI run
passed on all 9 variants plus the docs job (Linux, which found three bugs a Mac run could not).

- [x] Audit log (stage 08): append-only table with a trigger, `record()`, automatic login and
      permission events in Django; read-only admin. Django and FastAPI, multi-tenant, locally
- [x] ESLint and Prettier in hooks and CI (stages 04, 06): ran in the Django and FastAPI runs
- [x] Playwright smoke test and Testing Library (stage 05): Django with and without TLS, locally;
      the smoke test only covers the starter page, because the template has no login yet
- [x] Demo data (stage 03): `make seed` for Django. FastAPI has no user store, so the claim was
      reworded instead of built
- [x] Certificate expiry alert and cAdvisor (stage 09): targets scraped, rules evaluate
- [x] Grafana dashboard provisioned from code (stage 09): loaded into Grafana, every query valid
- [x] TLS with automated renewal (stage 07): HTTPS, redirect, HSTS and `certbot renew` run,
      locally. **Not tested:** issuing and renewing a real certificate (needs a public domain)
- [x] Release workflow refuses a tag without green CI (stage 06): query tested against this
      repo's runs; the workflow itself has not run on GitHub
- [x] `BRIEF.md`, `ACCESS.md`, `RISKS.md`, `DEPENDENCIES.md` in the template (stages 01, 12)
- [x] git-cliff changelog configuration (stage 04): produced a changelog from this repo's history
- [x] Committed `package-lock.json` and kept dependency volume
- [x] Faster automatic rollback: FastAPI crash now rolls back in about 140 s (was about 250 s)
- [x] File uploads in the dev stack: uploads go to `.dev-media`
- [x] The dev frontend no longer writes root-owned files (`npm ci` with a lockfile)

Known limits to carry forward: node-exporter cannot run on Docker Desktop for Mac (CI runs it);
the generated project's own `ci.yml` e2e job and the release gate are written but only their
commands, not the workflows, have been run.

## Phase 3: Operate and learn

| Done | Topic | Suggested default | Alternatives | Stage |
|---|---|---|---|---|
| [x] | Postmortem | Template in `registers/postmortems/` for Sev 1-2; actions as GitHub Issues with due dates | Longer incident log entry; hosted incident tool | 11 |
| [x] | Security incident response | Breach runbook including POPIA notification; patch deadlines by severity | Outsourced response retainer | 08, 11 |
| [x] | Release management | Release checklist, release notes, client notice | Feature flags; blue-green deploys | 06 |
| [x] | Reliability targets | One or two service level objectives with an error budget | Keep only the 99.5% availability target | 00, 09 |

Built and merged; CI passed on the pull request.

- Postmortem: `registers/postmortems/TEMPLATE.md`, stage 11 process, incident log kept for Sev 3
  and near-misses. Actions are GitHub Issues: the first postmortem lists four, to be created.
- Security incident response: breach steps, client message, POPIA section 22 path and patch
  deadlines in stage 11; the same steps in the generated runbook. The POPIA text is guidance,
  not legal advice, and the Regulator's form link is a placeholder to fill per client.
- Release management: stage 06 section, `docs/RELEASING.md` in the generated project.
- Reliability targets: two SLOs and a budget policy in stage 09; the `ErrorBudgetBurn` alert is
  in the template (its rule is checked to evaluate; it has not fired).
- **Practice incident:** `scripts/drill-incident.sh` was run once (Django): alert at 162 s,
  recovery 6 s, and it found that the Alertmanager receiver is a silent placeholder (postmortem
  `2026-12-07-drill-backend-stopped.md`). Not covered: message delivery, the external uptime
  check, and non-Django variants.

## Phase 4: Build well

| Done | Topic | Suggested default | Alternatives | Stage |
|---|---|---|---|---|
| [x] | Planning and estimation | Milestones, appetite per feature, Definition of Ready and Done | Scrum sprints; Kanban with work limits | 01 |
| [x] | UX and accessibility | Wireframes before build; WCAG 2.2 AA, checked with axe | Figma; Lighthouse only | 01, 05 |
| [x] | Threat modelling | One-page STRIDE at design time | OWASP Threat Dragon; abuse-case stories | 02, 08 |
| [x] | Code review when solo | PR self-review plus automated review | Peer swap; paid review for risky changes | 04 |
| [x] | API lifecycle | Versioning and deprecation policy; schema diff in CI | Schemathesis; Pact contract tests | 04, 05 |
| [x] | Performance and capacity | Latency budget; k6 before go-live | Locust; production monitoring only | 05, 09 |

Built; the boxes are ticked when the pull request's CI run passes.

- Planning and estimation: stage 01 (appetite, milestones, Definition of Ready and Done); the
  generated project has a user-story issue form and a pull request template.
- UX and accessibility: stage 01 and 05; an axe check runs inside the Playwright test. Checked to
  fail on a broken page, not only to pass on the starter. Keyboard and screen-reader passes are
  manual, and the stage says so.
- Threat modelling: `docs/THREAT_MODEL.md` in the generated project (STRIDE, pre-filled for this stack).
- Code review when solo: stage 04 and the pull request template. The AI review is advice only.
- API lifecycle: policy in stage 04; `scripts/api-diff.sh` (oasdiff) and a CI `api` job on pull
  requests. Tested for both frameworks: unchanged, additive, removed path and removed field.
  Both `me` endpoints now have typed responses so the check can see their fields.
- Performance and capacity: stage 05; `make loadtest` (k6) with a latency and error budget.
  **Limits:** the starter test only calls the home page and health check (the API is rate limited
  to 20 requests per second per address), so real journeys must be added per project; the
  generated project's own CI `api` job is not run by the playbook's CI, only its commands are.

## Phase 5: Product and upkeep

Privacy, support and supply chain: built and ticked after CI passed on all variants. **Not in this PR, and not something I can do
alone:** the *Managed stack* box needs a real product run for about three months (ADR-0007 now
says how the result is judged), and the phase's "done when" needs the playbook tried on one real
project.

- **Privacy:** `docs/PRIVACY.md` (retention schedule, request handling), `scripts/privacy.sh`
  (export, erase, purge audit rows; tested including the append-only trigger coming back on),
  stages 01 and 08, readiness items. Not covered: deleting the application's own product data
  (project specific), and legal review.
- **Support and feedback:** `docs/SUPPORT.md`, the *Bug or support request* issue form, stage 11
  section, readiness item. The form is not exercised on GitHub.
- **Supply chain:** `make sbom` / `scripts/supply-chain.sh` (CycloneDX per image; licence check on
  Python libraries, forbidden fails, restricted listed), in CI and the release workflow. Not
  covered: npm package licences, OS-package licences by design; the release workflow step is not run.

| Done | Topic | Suggested default | Alternatives | Stage |
|---|---|---|---|---|
| [x] | Privacy | Retention schedule; data access and deletion requests | Legal review per client | 01, 08 |
| [x] | Support and feedback | Intake channel, triage rhythm, user documentation | Help desk tool; shared mailbox | 11, 12 |
| [x] | Supply chain | Software bill of materials and licence check | Trivy (already used); Syft | 06, 08 |
| [ ] | Managed stack | Finish or reject ADR-0007 on one real product | Stay with ADR-0004 only | 02, 07 |
