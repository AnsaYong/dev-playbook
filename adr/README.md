# Architecture Decision Records (ADRs)

An **ADR** is a short, dated note recording one significant technical decision: the
situation, what was chosen, what was rejected, and what it costs. The `stages/` files say
*what* the default is; the ADR says *why*, so the choice can be questioned later without
guessing at the original reasoning.

## When to write one

- Adopting, replacing or dropping a default tool or pattern (see `../stages/00-principles.md`,
  principle 1).
- Deviating from a stage default on a project.
- Any choice that would be costly to reverse or hard to explain a year from now.

Not for routine work or status updates. Record decisions, not activity.

## How it works

1. Copy `0000-project-template.md` to the next free number, e.g. `0006-short-title.md`.
2. Fill in context, decision, alternatives and consequences. Include a concrete
   "revisit when" trigger.
3. Set the status to `Accepted` and commit it together with the stage, template or
   `../registers/tool-inventory.md` change it justifies.

ADRs are immutable once accepted: only the status line may change. To reverse a decision,
write a new ADR and mark the old one `Superseded by ADR-XXXX`.

## Index

| ADR | Decision | Applies to |
|---|---|---|
| [0001](0001-django-drf-react-monolith.md) | Django/DRF backend + React/Vite SPA as a modular monolith | All projects |
| [0002](0002-postgres-rls-multitenancy.md) | PostgreSQL 16 row-level security for multi-tenancy | Multi-tenant projects |
| [0003](0003-keycloak-oidc.md) | Keycloak (OIDC) for client-facing authentication | Projects with external users |
| [0004](0004-docker-compose-single-vm.md) | Docker Compose on a single Ubuntu LTS VM | All projects |
| [0005](0005-prometheus-grafana-external-uptime.md) | Prometheus + Grafana on-host, plus an external uptime check | All deployed projects |
| [0006](0006-fastapi-as-second-backend.md) | FastAPI + SQLAlchemy + Alembic as a second backend option, chosen in the one project template | Projects meeting the stage 02 criteria |
| [0007](0007-managed-saas-stack-for-own-products.md) | Managed SaaS stack as an alternative runtime (Proposed) | My own products meeting the gate conditions; never client work |
| [0008](0008-agent-instructions-versioned-in-the-repo.md) | Agent instructions (`CLAUDE.md`, `.claude/`) versioned in the repo and checked in CI | All projects |
| [0009](0009-typescript-frontend-generated-api-types.md) | TypeScript for the frontend, with API types generated from the backend's OpenAPI schema | All projects with a frontend |
| [0010](0010-server-runbook-in-the-project.md) | A server runbook inside every project, with a standard layout for files and logs | All deployed projects |
