# 07 — Deployment & infrastructure

**Goal:** a host that can be rebuilt from the runbook in under 4 hours.

## Default topology

```
Internet ─► Nginx (TLS, headers, rate limit) ─┬─► frontend static files
                                               ├─► backend (gunicorn + Django, or uvicorn + FastAPI) ─► PostgreSQL 16
                                               └─► Keycloak (optional)        ─► Postgres (keycloak db)
Monitoring profile: Prometheus, Grafana, node-exporter, postgres-exporter, Alertmanager
Backups: cron → scripts/backup.sh → local volume + off-site copy
```

## Host baseline (Ubuntu 24.04 LTS VM)

- [ ] Sized: 4 vCPU / 8 GB RAM / 100 GB disk minimum for a backend+Postgres+Keycloak+monitoring stack
- [ ] Separate disk/volume for Docker data and backups where possible
- [ ] Unattended security upgrades enabled (`unattended-upgrades`)
- [ ] SSH: key-only, no root login, fail2ban
- [ ] Firewall (ufw): only 22 (restricted source), 80, 443 open
- [ ] Docker installed from Docker's apt repo; `live-restore: true`, log rotation in `daemon.json`
- [ ] Time sync (chrony/systemd-timesyncd) on
- [ ] Host-level monitoring via node-exporter
- [ ] Hostname, IP, owner, access contacts recorded in project `docs/RUNBOOK.md`

## Compose conventions

- Every service has `restart: unless-stopped` and a `healthcheck`.
- `depends_on: condition: service_healthy` for startup order.
- Named volumes for state; no state in containers.
- Resource limits on everything (`deploy.resources.limits`), so one runaway can't kill the host.
- Images pinned to minor version (e.g. `postgres:16.4`), never `latest`.
- Logs: json-file driver with `max-size`/`max-file` set.

## TLS

- Public hostname: Let's Encrypt via certbot (or Caddy if Nginx not required). Answering yes to
  the template's `use_tls` question adds HTTPS to Nginx, a `certbot` service that renews
  certificates twice a day, and a `CertExpiring` alert. Order on a new server:
  `make tls-init STEP=dummy`, then the first `make deploy`, then
  `make tls-init STEP=issue EMAIL=you@example.com`. Real certificates are rate limited, so
  rehearse with `scripts/tls-init.sh issue you@example.com --staging` first (browsers do not
  trust staging certificates).
- Internal-only hostname: client's internal CA cert; record expiry date and set an alert 30 days before.

## Deviate when

- Client provides Kubernetes/OpenShift → convert Compose with care; ADR required.
- Multiple clients on one host → separate Compose projects, networks and DB roles per client.
