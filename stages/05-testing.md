# 05 — Testing

**Goal:** confidence to deploy on a Friday — or at least to deploy without fear.

## Default test layers

| Layer | Tool | What it covers | Runs |
|---|---|---|---|
| Unit | pytest (+ pytest-django for Django) | business logic, calculations, parsers (e.g. TIMA/MLA exports) | every commit |
| API/integration | pytest + DRF APIClient (Django) or FastAPI TestClient, real Postgres in CI | endpoints, permissions, **tenant isolation**, migrations | every commit |
| Frontend | Vitest + Testing Library (`make test`) | components with logic | every commit |
| End-to-end | Playwright (`make e2e`) | 3–5 critical journeys (login, upload, view report). The template ships one smoke test; add one per journey | every pull request, in CI |
| Restore test | `scripts/restore-test.sh` | backups actually restore | weekly, automated |
| Load (optional) | k6 or Locust | expected peak × 3 | before go-live / big change |

## Non-negotiable tests

1. **Tenant isolation:** for every tenant-scoped endpoint, a test that user of tenant A gets
   404/403 on tenant B's objects. Plus a DB-level test that RLS blocks a raw query. A test that
   switches to a restricted role proves the policy only; the **running app's own role** is
   checked by `/health/ready` and must not be a superuser.
2. **Permissions:** anonymous → 401; wrong role → 403.
3. **Migrations:** CI runs `makemigrations --check` (Django) or `alembic check` (FastAPI) and applies all migrations to an empty DB.
4. **Health endpoints** return 200 when healthy and non-200 when the DB is down.

## Coverage

Aim for ~80 % on backend business logic; don't chase the number on glue code.
Coverage reported in CI, not enforced as a gate initially.

## Test data

- factory_boy factories, never fixtures copied from production.
- Anonymised production snapshots only for staging, never on a laptop.

## Checklist

- [ ] Tests run in CI against Postgres (not SQLite)
- [ ] Tenant-isolation tests exist for each tenant-scoped model
- [ ] E2E smoke covers login + one core workflow
- [ ] Restore test scheduled and green
