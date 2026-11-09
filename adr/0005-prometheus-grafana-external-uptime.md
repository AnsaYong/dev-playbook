# ADR-0005: Prometheus + Grafana on-host, plus an external uptime check

- **Date:** 2026-11-08
- **Status:** Accepted
- **Applies to:** all deployed projects

## Context

I need metrics, dashboards and alerting that work on isolated on-prem hosts, and I need to
know when the whole host is down, which on-host monitoring can't detect.

## Decision

Prometheus, Grafana, Alertmanager, node-exporter and postgres-exporter as a Compose profile
(`monitoring`) on each host; dashboards and alert rules provisioned from git. Plus an
external HTTP check of `/health/ready` from outside the host (Uptime Kuma on a separate
cheap VPS, or a SaaS checker), alerting to my phone.

## Alternatives considered

| Option | Why not |
|---|---|
| Grafana Cloud / Datadog | Cost and data egress from client networks |
| Only uptime checks | No insight into why things fail |
| ELK for logs | Heavy; Loki later if needed |

## Consequences

- **Good:** works offline; same dashboards everywhere; config in git.
- **Bad:** ~1 GB RAM overhead; Grafana is another admin surface to secure.
- **Revisit when:** I run > 5 hosts — then centralise via Prometheus federation or remote-write.
