# ADR-0001: Django/DRF backend + React/Vite SPA as a modular monolith

- **Date:** 2026-11-08
- **Status:** Accepted
- **Applies to:** all projects

## Context

I build data-heavy, multi-user web apps (client data portals, sample tracking, compliance
tools) alone. I need batteries-included auth, admin, ORM and migrations, strong Python data
tooling (pandas, numpy) next to the web layer, and a responsive UI for dashboards.

## Decision

Python 3.12 + Django 5 + DRF for the backend, React 18 + Vite for the frontend, deployed as
one backend service plus static frontend behind Nginx. Domain separation via Django apps,
not separate services.

## Alternatives considered

| Option | Why not |
|---|---|
| FastAPI | No admin, auth, migrations out of the box; more assembly for a solo dev |
| Next.js full-stack | Splits data logic away from the Python scientific stack |
| Microservices | Operational cost far exceeds benefit at my scale |
| Django templates + HTMX | Good for simple CRUD; weaker for rich interactive dashboards. Acceptable for internal tools — write a project ADR |

## Consequences

- **Good:** one language for data and web; Django admin gives free back-office; well known.
- **Bad:** two build toolchains (pip + npm); SPA auth needs care (OIDC/PKCE).
- **Revisit when:** a workload needs independent scaling or a different runtime.
