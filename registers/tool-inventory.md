# Tool inventory

Only tools that are **current defaults**. Reviewed yearly (January) or when an ADR changes one.
Delete rows for tools no longer used; history lives in git.

| Stage | Tool | Purpose | Version policy | Licence / cost | ADR | Last reviewed |
|---|---|---|---|---|---|---|
| 01 | GitHub Issues/Projects | backlog, requirements | SaaS | free (private repos) | – | 2026-11-08 |
| 02 | Mermaid | diagrams in Markdown | – | MIT | – | 2026-11-08 |
| 02 | Python | backend language | 3.12.x | PSF | 0001 | 2026-11-08 |
| 02 | Django + DRF | backend framework | 5.x / 3.15+ | BSD | 0001 | 2026-11-08 |
| 02 | FastAPI | backend framework, alternative to Django (stage 02 criteria) | 0.x; read release notes on upgrade | MIT | 0006 | 2026-11-12 |
| 02 | SQLAlchemy + Alembic | ORM and migrations for FastAPI projects | 2.1.x / 1.x | MIT | 0006 | 2026-11-12 |
| 07 | Uvicorn | ASGI server for FastAPI projects | 0.x | BSD-3-Clause | 0006 | 2026-11-12 |
| 02 | React + Vite | frontend | 18.x / 5.x | MIT | 0001 | 2026-11-08 |
| 02 | PostgreSQL | database | 16.x | PostgreSQL | 0002 | 2026-11-08 |
| 02 | Keycloak | identity / OIDC | latest minor of current major | Apache-2.0 | 0003 | 2026-11-08 |
| 03 | copier | project scaffolding | 9.x | MIT | – | 2026-11-08 |
| 03 | Docker Engine + Compose v2 | containers | stable channel | Apache-2.0 | 0004 | 2026-11-08 |
| 03 | make | task runner | system | GPL | – | 2026-11-08 |
| 04 | ruff | Python lint/format | pinned in pre-commit | MIT | – | 2026-11-08 |
| 04 | ESLint + Prettier | JS lint/format | pinned in package.json | MIT | – | 2026-11-08 |
| 04 | pre-commit | git hooks | pinned | MIT | – | 2026-11-08 |
| 04 | gitleaks | secret scanning | pinned | MIT | – | 2026-11-08 |
| 04 | drf-spectacular | OpenAPI schema | pinned | BSD | – | 2026-11-08 |
| 05 | pytest + pytest-django | backend tests | pinned | MIT | – | 2026-11-08 |
| 05 | factory_boy | test data | pinned | MIT | – | 2026-11-08 |
| 05 | Vitest + Testing Library | frontend tests | pinned | MIT | – | 2026-11-08 |
| 05 | Playwright | E2E | pinned | Apache-2.0 | – | 2026-11-08 |
| 06 | GitHub Actions | CI | SaaS | free tier | – | 2026-11-08 |
| 06 | GHCR | image registry | SaaS | free tier | – | 2026-11-08 |
| 06 | Dependabot | dependency updates | SaaS | free | – | 2026-11-08 |
| 06 | Trivy | image scanning | pinned action | Apache-2.0 | – | 2026-11-08 |
| 06 | pip-audit / npm audit | dependency CVEs | latest | Apache-2.0 / – | – | 2026-11-08 |
| 07 | Ubuntu Server | host OS | 24.04 LTS | free | 0004 | 2026-11-08 |
| 07 | Nginx | reverse proxy, TLS | 1.27.x | BSD | – | 2026-11-08 |
| 07 | certbot | TLS certs (public) | distro | Apache-2.0 | – | 2026-11-08 |
| 08 | Bitwarden / 1Password | secrets & credential handover | SaaS | paid | – | 2026-11-08 |
| 09 | Prometheus + Alertmanager | metrics, alerts | 2.x / 0.27+ | Apache-2.0 | 0005 | 2026-11-08 |
| 09 | Grafana | dashboards | 11.x | AGPL-3.0 | 0005 | 2026-11-08 |
| 09 | Uptime Kuma | external uptime | latest | MIT | 0005 | 2026-11-08 |
| 09 | Sentry / GlitchTip | error tracking | SaaS / self-host | paid tier / MIT | – | 2026-11-08 |
| 10 | pg_dump | DB backup | matches server major | PostgreSQL | – | 2026-11-08 |
| 10 | restic | encrypted off-site backups | 0.17+ | BSD | – | 2026-11-08 |

## Candidates (not defaults — trial in a side project, then ADR)

| Tool | Would replace | Why interesting |
|---|---|---|
| uv | pip | much faster installs, lockfiles |
| Procrastinate | Celery + Redis | Postgres-backed task queue, one less service |
| Loki | grep on Docker logs | central log search |
