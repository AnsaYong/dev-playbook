# 02 — Architecture & design

**Goal:** the simplest architecture that meets the NFRs, with every significant choice
recorded.

## Default stack (see ADRs 0001–0005)

| Layer | Default |
|---|---|
| Backend | Python 3.12, Django 5 + Django REST Framework |
| Frontend | React 18 + Vite (SPA), served as static files by Nginx |
| Database | PostgreSQL 16; row-level security (RLS) for multi-tenant isolation |
| Auth | Keycloak (OIDC) when there are external clients/SSO; Django auth for internal tools |
| Reverse proxy | Nginx (TLS termination, security headers, static files) |
| Runtime | Docker Compose on a single Ubuntu LTS VM |
| Monitoring | Prometheus + Grafana + Alertmanager; external uptime check |
| Background jobs | None until needed; then Celery + Redis, or Postgres-backed queue (Procrastinate) |

**Shape:** a modular monolith. One deployable backend, apps separated by domain
(`tenants`, `samples`, `reports`…), no microservices.

## Why

- I know this stack; every project uses the same one, so fixes and knowledge transfer.
- A monolith on one VM is the most resilient option *for a solo operator*: fewer moving parts,
  fewer network failure modes, one thing to back up.
- RLS means a bug in a Django view cannot leak tenant A's data to tenant B.

## Deviate when

- Real need for horizontal scale (sustained load one VM can't handle) → ADR first.
- Heavy numeric/ML workloads → separate worker service with its own image, still in Compose.
- Client mandates their cloud/stack → write an ADR noting what of the playbook no longer applies.

## Design artefacts (in each project's `docs/`)

- `ARCHITECTURE.md`: context diagram, container diagram (Mermaid), data flow, trust boundaries
- `docs/adr/`: project-specific decisions
- Data model: ERD generated from the schema (e.g. `django-extensions graph_models`), not hand-drawn

## Checklist

- [ ] Context + container diagrams drawn
- [ ] Trust boundaries marked (internet ↔ Nginx ↔ app ↔ DB)
- [ ] Tenancy enforcement point decided and documented (RLS policy per table)
- [ ] State inventory: every place data is stored (DB, media volume, Keycloak DB) — all must be backed up
- [ ] External dependencies listed with failure behaviour (what happens if it's down?)
- [ ] ADR written for anything that departs from the default stack
