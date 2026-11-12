# 09 — Observability

**Goal:** I learn something is wrong before the client does, and I can tell why.

## Default

| Signal | Tool | Notes |
|---|---|---|
| Metrics | Prometheus + django-prometheus (Django) or prometheus-fastapi-instrumentator (FastAPI), node-exporter, postgres-exporter, cAdvisor | scrape every 30 s, keep 30 days |
| Dashboards | Grafana | one dashboard per project: traffic, errors, latency p95, DB, host |
| Alerts | Alertmanager → email + Telegram/Slack | only actionable alerts |
| External uptime | Uptime Kuma (self-hosted elsewhere) or UptimeRobot/Better Stack | checks `/health/ready` from outside the host |
| Logs | Docker json-file with rotation; structured JSON logs from the backend | add Loki only when grep stops being enough |
| Errors | Sentry (or self-hosted GlitchTip) | stack traces with release tag |

**Key point:** monitoring that runs on the same host can't tell you the host is down.
The external uptime check is mandatory.

## Health endpoints (in template)

- `/health/live` — process is up (no dependencies). Used by Docker healthcheck.
- `/health/ready` — DB reachable, migrations applied. Used by uptime monitor and deploy script.

## Starter alert rules

| Alert | Condition | Severity |
|---|---|---|
| SiteDown | external check fails 2× in a row | page |
| HighErrorRate | 5xx > 5 % for 5 min | page |
| DiskFilling | disk free < 15 % | warn; < 5 % page |
| BackupStale | last successful backup > 26 h | page |
| RestoreTestFailed | last restore test failed or > 8 days old | warn |
| CertExpiring | TLS cert < 21 days | warn |
| PostgresDown | pg_up == 0 for 1 min | page |
| HighMemory | host memory > 90 % for 10 min | warn |

## Checklist

- [ ] External uptime check configured with alert to phone
- [ ] Grafana dashboard provisioned from code (not hand-built only)
- [ ] Backup/restore-test success exposed as metrics (textfile collector) and alerted
- [ ] Sentry DSN set; releases tagged
- [ ] Alert test performed: stop a container, confirm the alert arrives
