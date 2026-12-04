# 10 — Backup & disaster recovery

**Goal:** meet RPO/RTO from `00-principles.md`, proven by automated restore tests.

## What to back up (state inventory)

| Item | Method |
|---|---|
| App database | `pg_dump -Fc` nightly as the `backup` role (`scripts/backup.sh`) |
| Keycloak database | same script, separate dump |
| Media/uploads volume | restic snapshot |
| `.env` and TLS certs | encrypted copy in password manager / restic |
| Grafana dashboards | provisioned from git, so not needed |
| Code & images | GitHub + GHCR, so not needed |

## 3-2-1 rule

3 copies, 2 different media, 1 off-site. Default:

1. Local dump on the backup volume (14 daily, 8 weekly kept).
2. Off-site encrypted copy via restic (S3-compatible bucket, Backblaze B2, or a client NAS).
3. Production DB itself.

If the client forbids off-site copies, get that in writing and use a second physical host
they own.

## Restore testing (automated)

`scripts/restore-test.sh` runs weekly via cron:
1. Takes the latest dump.
2. Restores into a throwaway Postgres container.
3. Runs sanity queries (table counts > 0, latest record date recent).
4. Writes a success timestamp metric → Prometheus alerts if stale or failed.

## DR runbook (copy into each project's `docs/RUNBOOK.md`)

1. Provision Ubuntu VM per `07-deployment-infrastructure.md` host baseline.
2. Install Docker; clone repo; restore `.env` from password manager.
3. `docker compose pull` the last good tag.
4. Restore DB: `scripts/restore.sh <dump>` (also restores ownership and grants); restore media from restic.
5. `make up`; verify `/health/ready`; run E2E smoke.
6. Update DNS / tell the client's IT the new IP.
7. Log the event in `registers/incident-log.md`; record actual RTO.

## Checklist

- [ ] Backup cron installed and first run verified
- [ ] Off-site copy working and encrypted
- [ ] Restore test automated and alerting
- [ ] Full DR drill done once per project per year (time it — that's your real RTO)
- [ ] Backup encryption key stored separately from the backups
