# ADR-0002: PostgreSQL 16 with row-level security for multi-tenancy

- **Date:** 2026-11-08
- **Status:** Accepted
- **Applies to:** all multi-tenant projects

## Context

Client portals hold confidential data from competing companies in one system. An app-layer
filtering bug (a missed `.filter(tenant=...)`) must not leak data across tenants.

## Decision

Shared database, shared schema, `tenant_id` on every tenant-scoped table, enforced by
PostgreSQL RLS policies keyed on a per-request session setting (`app.tenant_id`) set by
Django middleware. The app connects as a non-superuser role so RLS cannot be bypassed.

## Alternatives considered

| Option | Why not |
|---|---|
| App-layer filtering only | One bug = data breach |
| Schema-per-tenant (django-tenants) | Migrations multiply per tenant; harder backups and reporting |
| Database-per-tenant | Strongest isolation, heaviest ops; reserve for clients that contractually demand it |

## Consequences

- **Good:** defence in depth; single backup; cross-tenant admin reporting possible via a privileged role.
- **Bad:** RLS policies must be added in migrations for each new table; connection pooling must reset the session variable per request.
- **Revisit when:** a client requires physical separation → DB-per-tenant for that client only.
