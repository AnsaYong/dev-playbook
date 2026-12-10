# Project readiness checklist

Copy into each project as `docs/READINESS.md`. A system is **not live** for an external
client until every item in sections A–D is ticked or has a written, dated exception.

Project: ________  Owner: ________  Target go-live: ________

## A. Foundations
- [ ] Brief, success metric, data classification, tenancy model agreed (stage 01)
- [ ] Architecture + trust boundaries documented; deviations have ADRs (02)
- [ ] Threat model filled in; every gap is a story (02, 08)
- [ ] Milestones with appetites in the brief; stories follow the issue template (01)
- [ ] `make up` works from clean clone; `.env.example` complete (03)
- [ ] `CLAUDE.md` filled in and `make check-agent ARGS=--final` passes; each "Never" rule says where it is enforced (13)
- [ ] Branch protection on `main`; CI required (04, 06)

## B. Quality
- [ ] Tests run in CI on Postgres; tenant-isolation tests green (05)
- [ ] E2E smoke for login + one core workflow; axe accessibility check passes on every screen, and each main screen was walked with the keyboard (05)
- [ ] Latency budget agreed; `make loadtest` meets it at expected peak × 3; capacity figure recorded (05)
- [ ] API changes since go-live are additive, or follow the deprecation policy (04)
- [ ] `make lint` passes, including the TypeScript check, with no `any` or `@ts-ignore`; `make api-types` leaves nothing to commit (04)
- [ ] Deploy script with auto-rollback; rollback tested once (06)
- [ ] Dependabot enabled (06)

## C. Security
- [ ] Production config check clean: `manage.py check --deploy` (Django) or `python -m app.checks` (FastAPI) (08)
- [ ] App database role is not a superuser; `/health/ready` shows `rls: ok` if multi-tenant (08)
- [ ] MFA for admins; all default passwords changed (08)
- [ ] No secrets in git history (gitleaks full scan) (08)
- [ ] Trivy: no unfixed CRITICAL (08)
- [ ] Security headers and TLS verified (08)
- [ ] Audit log on (08)
- [ ] `make sbom` passes (no forbidden licence); restricted licences have a decision in DEPENDENCIES.md (08)
- [ ] `docs/PRIVACY.md` filled in: every kind of personal data has a retention period, and a deletion request was rehearsed once (01, 08)

## D. Resilience & operations
- [ ] Host baseline done (07)
- [ ] Server runbook followed (`runbook/`): standard folders, host logs rotated, cron output in `/var/log/<project>/`, exceptions written down (07, 11)
- [ ] External uptime check alerting to phone (09)
- [ ] Alertmanager receiver filled in; a test alert reached my phone (09)
- [ ] Nightly backup + encrypted off-site copy (10)
- [ ] Automated weekly restore test green (10)
- [ ] DR drill done; measured RTO = ____ h (10)
- [ ] Runbook complete: deploy, rollback, restore, restart, logs, contacts (11)
- [ ] Support/SLA terms agreed with client, and `docs/SUPPORT.md` filled in: one intake channel, daily triage, user documentation exists (11)
- [ ] Reliability targets (availability and request success) and the error-budget policy written in the brief (09)
- [ ] Breach steps and the client's POPIA contact path filled in in the runbook; practice incident run (08, 11)

## E. Handover-ready (before contract end or leave)
- [ ] ACCESS.md, RISKS.md, DEPENDENCIES.md current (12)
- [ ] Successor/staging deploy from runbook succeeded (12)

## Exceptions

| Item | Reason | Accepted by | Date | Revisit |
|---|---|---|---|---|
| | | | | |
