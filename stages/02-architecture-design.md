# 02 — Architecture & design

**Goal:** the simplest architecture that meets the NFRs, with every significant choice
recorded.

## Default stack (see ADRs 0001–0006)

| Layer | Default |
|---|---|
| Backend | Python 3.12, Django 5 + Django REST Framework (default), or FastAPI + SQLAlchemy 2 + Alembic when the criteria below say so |
| Frontend | React 18 + TypeScript + Vite (SPA), served as static files by Nginx ([ADR-0009](../adr/0009-typescript-frontend-generated-api-types.md)) |
| Database | PostgreSQL 16; row-level security (RLS) for multi-tenant isolation |
| Auth | Keycloak (OIDC) when there are external clients/SSO; Django auth for internal Django tools |
| Reverse proxy | Nginx (TLS termination, security headers, static files) |
| Runtime | Docker Compose on a single Ubuntu LTS VM |
| Monitoring | Prometheus + Grafana + Alertmanager; external uptime check |
| Background jobs | None until needed; then Celery + Redis, or Postgres-backed queue (Procrastinate) |

**Shape:** a modular monolith. One deployable backend, apps separated by domain
(`tenants`, `samples`, `reports`…), no microservices.

## Choosing the backend framework

Decide this once, before scaffolding. It is the `backend_framework` question in the project
template. **Default to Django; pick FastAPI only when a FastAPI reason applies and no Django
reason outweighs it.**

| Pick **Django + DRF** when | Pick **FastAPI** when |
|---|---|
| Staff need a back-office to view and edit data (the Django admin is free) | The service is API-only and nobody needs an admin UI |
| The domain is many related tables with forms, permissions and reports | There are few endpoints, mostly orchestrating instruments, files or other services |
| You want auth, sessions and migrations built in | The work is I/O-bound and concurrent: many slow calls, websockets or streaming |
| You are unsure | A Python model or numeric pipeline is served as a service (see "Deviate when") |

Everything else is identical for both: React/TypeScript/Vite frontend, PostgreSQL with RLS, Keycloak,
Nginx, Docker Compose, Prometheus/Grafana, backups and the deploy scripts. What differs:

| Concern | Django | FastAPI |
|---|---|---|
| Object-relational mapper (ORM) and migrations | Django ORM, `migrate` | SQLAlchemy 2, Alembic (`alembic upgrade head`) |
| Tenant isolation hook | Middleware sets `app.tenant_id` | Session hook sets it per transaction |
| Auth | DRF authentication class | Dependency that validates the Keycloak token |
| Production config check | `manage.py check --deploy` | `python -m app.checks` |
| Admin UI | Django admin | None; build or skip |

State which reason applied in one line of the project's `docs/ARCHITECTURE.md`. No new ADR
is needed, because ADR-0006 already covers the choice.

## Why

- I know this stack; every project uses the same one, so fixes and knowledge transfer.
- A monolith on one VM is the most resilient option *for a solo operator*: fewer moving parts,
  fewer network failure modes, one thing to back up.
- RLS means a bug in a view or route cannot leak tenant A's data to tenant B.

## Deviate when

- Real need for horizontal scale (sustained load one VM can't handle) → ADR first.
- Heavy numeric/ML workloads → separate worker service with its own image, still in Compose.
- Client mandates their cloud/stack → write an ADR noting what of the playbook no longer applies.

## Design artefacts (in each project's `docs/`)

- `ARCHITECTURE.md`: context diagram, container diagram (Mermaid), data flow, trust boundaries
- `DIAGRAMS.md`: how every diagram is drawn: Mermaid in Markdown, starters for each type, and the rules (one sentence above each, about 15 nodes, no colour alone, nothing secret). The template tests that its diagrams parse. Limit: Pandoc, which builds this playbook's Word and PDF editions, does not draw Mermaid, so a block comes out as code; this playbook's own stage files therefore contain no Mermaid.
- `docs/adr/`: project-specific decisions
- Data model: ERD generated from the schema (Django: `django-extensions graph_models`; FastAPI: from the database), not hand-drawn

## Threat model

Once, at design time, fill in `docs/THREAT_MODEL.md` (generated into each project). It takes under
an hour and is one page: the assets, the trust boundaries (the diagram you already drew), a STRIDE
table (spoofing, tampering, repudiation, information disclosure, denial of service, elevation of
privilege) with what stops each today, and two or three abuse cases in plain words.

Each gap becomes a story. Re-read the page whenever a new entry point, integration or kind of data
appears, and add a line to its review log. The controls it refers to are in stage 08.

**Alternatives.** OWASP Threat Dragon draws data-flow diagrams and keeps threats in a file, worth it
when the diagram is large or a client asks for one. Abuse-case stories ("as an attacker, I...")
inside the issue tracker suit a very small system.

## Checklist

- [ ] Context + container diagrams drawn
- [ ] Each diagram has its one-sentence description and follows `docs/DIAGRAMS.md`
- [ ] Trust boundaries marked (internet ↔ Nginx ↔ app ↔ DB)
- [ ] Tenancy enforcement point decided and documented (RLS policy per table)
- [ ] State inventory: every place data is stored (DB, media volume, Keycloak DB) — all must be backed up
- [ ] External dependencies listed with failure behaviour (what happens if it's down?)
- [ ] ADR written for anything that departs from the default stack
- [ ] Threat model (`docs/THREAT_MODEL.md`) filled in; every gap is a story
