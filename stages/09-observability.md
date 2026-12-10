# 09 — Observability

**Goal:** I learn something is wrong before the client does, and I can tell why.

## Default

| Signal | Tool | Notes |
|---|---|---|
| Metrics | Prometheus + django-prometheus (Django) or prometheus-fastapi-instrumentator (FastAPI), node-exporter, postgres-exporter, cAdvisor | scrape every 30 s, keep 30 days |
| Dashboards | Grafana | one dashboard per project: traffic, errors, latency p95, DB, host |
| Alerts | Alertmanager → email + Telegram/Slack | only actionable alerts |
| External uptime | Uptime Kuma (self-hosted elsewhere) or UptimeRobot/Better Stack | checks `/health/ready` from outside the host |
| Logs | Docker json-file with rotation; structured JSON logs from the backend. Files the host itself writes (cron output) go to `/var/log/<project>/` with a logrotate rule | add Loki only when grep stops being enough |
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
| ErrorBudgetBurn | > 3 % of requests are 5xx over 6 h (30 min sustained) | warn |

## Reliability targets (service level objectives)

A service level objective (SLO) is an internal target you measure; the SLA is the promise in the
contract. Set the SLOs equal to or tighter than the SLA, and keep only two so that they actually
get looked at. The *error budget* is the amount of failure the target allows: while budget is
left you can ship; when it is gone you stop and fix reliability.

| SLO | Target (per calendar month) | Error budget | Measured by |
|---|---|---|---|
| Availability | 99.5 % of the external checks of `/health/ready` succeed | ≈ 3.6 h of failed checks | The external uptime service's monthly report |
| Successful requests | 99 % of responses are not 5xx | 1 % of requests | Prometheus (query below) |

If the contract has no availability figure, use these numbers as the SLA you offer. If it has
one, change the first row to match.

```
# Share of requests that failed over the last 30 days (budget: 0.01)
1 - (sum(increase(<ok-counter>[30d])) / sum(increase(<all-counter>[30d])))
```

Use the counters from `monitoring/alerts.yml` (`HighErrorRate`): `http_requests_total` for
FastAPI, `django_http_responses_total_by_status_total` for Django.

**Budget policy**

| Budget spent | What happens |
|---|---|
| Under 50 % | Normal releases |
| 50-100 % | Releases are fixes only; the client is told the target is at risk |
| Used up | No feature releases until next month; a postmortem names the biggest cause; the client is told |

Planned downtime counts against the availability budget unless the contract excludes it. Review
both numbers in the monthly alert review (stage 11). The template alerts `ErrorBudgetBurn` when
more than 3 % of requests failed over the last 6 hours (at that rate the budget lasts about 10 days): a warning for the slow leaks that `HighErrorRate`, which needs 5 % for 5 minutes, does not catch.

**Alternative:** keep only the single availability target, and skip the budget policy. Choose this
when the contract is silent and the client does not care; write that decision in `docs/RISKS.md`.

## Checklist

- [ ] External uptime check configured with alert to phone
- [ ] Grafana dashboard provisioned from code (not hand-built only)
- [ ] Backup/restore-test success exposed as metrics (textfile collector) and alerted
- [ ] Sentry DSN set; releases tagged
- [ ] SLOs and budget policy written in the project brief; the monthly figures are looked at
- [ ] Alertmanager receiver filled in, and an alert test performed: stop a container (`scripts/drill-incident.sh` does this) and confirm the message **arrives** on your phone, not only in Alertmanager
