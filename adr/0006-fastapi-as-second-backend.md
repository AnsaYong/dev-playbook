# ADR-0006: FastAPI + SQLAlchemy + Alembic as a second backend option

- **Date:** 2026-11-12
- **Status:** Accepted
- **Applies to:** projects that meet the FastAPI criteria in `stages/02-architecture-design.md`

## Context

ADR-0001 makes Django/DRF the default backend because most projects are data-heavy portals
that need an admin, an object-relational mapper (ORM) and migrations out of the box. Some projects are not like that:
API-only services, integrations that mostly wait on instruments, files or other APIs, and
services that wrap a Python model or numeric pipeline. For these the Django admin and forms
add little, and async I/O is a better fit. The rest of the stack (React/Vite, PostgreSQL
with row-level security (RLS), Keycloak, Nginx, Compose, monitoring, backups) is just as right for them.

## Decision

FastAPI with SQLAlchemy 2 (sync sessions, psycopg 3) and Alembic is an approved second backend.
It is chosen at scaffold time through the `backend_framework` question of the **single**
project template. Django stays the default; the criteria for choosing FastAPI are in
`stages/02-architecture-design.md`. Both backends honour the same contract, so everything
outside `backend/` is shared: `/health/live`, `/health/ready`, `/metrics`, `/api/v1/...`,
`POSTGRES_*` settings, `dev` and `prod` Docker targets, and a migrate step that deploy,
CI and restore tests call.

## Alternatives considered

| Option | Why not |
|---|---|
| Two separate templates | Doubles upkeep of the ~35 files that do not depend on the framework (Compose, Nginx, CI, deploy, backup, monitoring) and they drift apart |
| Django only | Forces an admin, ORM and settings system onto services that need none of them |
| Django with async views or Django Ninja | Keeps Django's weight; worth revisiting if FastAPI projects never need to diverge from Django's data layer |
| Flask or other micro-frameworks | No gain over FastAPI here, and less built-in validation and OpenAPI |

## Consequences

- **Good:** one template and one operational model for both; the same deploy, backup and monitoring.
- **Bad / costs:** every shared-file change must be checked against both variants; FastAPI has
  no admin; it is pre-1.0 and ships breaking changes in minor releases; tenant isolation, auth and
  production config checks are separate implementations to keep in step with the Django ones.
- **Revisit when:** no project has used FastAPI after 12 months (remove it), or the two backends
  need different Compose, CI or deploy files (split the template).
