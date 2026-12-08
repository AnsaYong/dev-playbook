# 05 — Testing

**Goal:** confidence to deploy on a Friday — or at least to deploy without fear.

## Default test layers

| Layer | Tool | What it covers | Runs |
|---|---|---|---|
| Unit | pytest (+ pytest-django for Django) | business logic, calculations, parsers (e.g. TIMA/MLA exports) | every commit |
| API/integration | pytest + DRF APIClient (Django) or FastAPI TestClient, real Postgres in CI | endpoints, permissions, **tenant isolation**, migrations | every commit |
| Frontend | Vitest + Testing Library (`make test`) | components with logic | every commit |
| End-to-end | Playwright (`make e2e`) | 3–5 critical journeys (login, upload, view report). The template ships a smoke test; add one per journey | every pull request, in CI |
| Accessibility | axe inside the Playwright test (`make e2e`) | WCAG 2.2 AA violations that a tool can detect, per screen | every pull request, in CI |
| Restore test | `scripts/restore-test.sh` | backups actually restore | weekly, automated |
| Load | k6 (`make loadtest`) | the latency budget and error rate under expected peak × 3 | before go-live and before a big change |

## Non-negotiable tests

1. **Tenant isolation:** for every tenant-scoped endpoint, a test that user of tenant A gets
   404/403 on tenant B's objects. Plus a DB-level test that RLS blocks a raw query. A test that
   switches to a restricted role proves the policy only; the **running app's own role** is
   checked by `/health/ready` and must not be a superuser.
2. **Permissions:** anonymous → 401; wrong role → 403.
3. **Migrations:** CI runs `makemigrations --check` (Django) or `alembic check` (FastAPI) and applies all migrations to an empty DB.
4. **Health endpoints** return 200 when healthy and non-200 when the DB is down.

## Accessibility

The standard is WCAG 2.2 AA (stage 01). The template's browser test runs axe against the home
page and fails on detectable violations; add the same three lines for each screen you build. Axe
cannot judge whether a page makes sense without a mouse, so before go-live also walk every
main screen with the keyboard only, and once with a screen reader. Record what you fixed in the
pull request.

## Performance and capacity

Decide what "fast enough" means before measuring it, and write it in the brief:

- **Latency budget:** 95 % of responses under 500 ms for interactive calls (the default), or the
  figure the client names. Reports and uploads get their own, looser budget.
- **Error budget:** under 1 % of requests fail (matches the success objective in stage 09).
- **Load:** expected peak concurrent users × 3, so that a good day has headroom.

`make loadtest` runs `loadtest/smoke.js` with k6 against the production-like stack and exits
non-zero when either budget is missed. Set `VUS`, `DURATION` and `P95_MS` from the brief. The
starter only requests the home page and the health check; add the real user journeys as they
appear. Nginx limits the API to 20 requests per second per address, so test journeys that call the
API against a staging copy with that limit raised, or from several addresses.

**Capacity** is the load at which a budget is first missed. Raise `VUS` until it fails and record
the number and the date in `docs/ARCHITECTURE.md`. If the expected peak × 3 is above it, fix the
slowest query first (check with `EXPLAIN ANALYZE`); only then consider a bigger VM. Run the test
again before go-live and after any change that touches queries or the database.

**Alternatives.** Locust describes journeys in Python, a better fit when they are long and
branching. For a small internal tool, watching the latency panel in Grafana (stage 09) after
release may be all you need; write that decision in `docs/RISKS.md`.

## Coverage

Aim for ~80 % on backend business logic; don't chase the number on glue code.
Coverage reported in CI, not enforced as a gate initially.

## Test data

- factory_boy factories, never fixtures copied from production.
- Anonymised production snapshots only for staging, never on a laptop.

## Checklist

- [ ] Tests run in CI against Postgres (not SQLite)
- [ ] Tenant-isolation tests exist for each tenant-scoped model
- [ ] E2E smoke covers login + one core workflow, and the axe check passes on every screen
- [ ] Latency budget and expected peak are in the brief; `make loadtest` meets them, and the capacity figure is recorded
- [ ] Restore test scheduled and green
