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
| 05 | axe-core (via @axe-core/playwright) | accessibility checks in the browser test | pinned in package.json | MPL-2.0 | – | 2026-12-07 |
| 05 | k6 | load tests (`make loadtest`) | pinned image tag | AGPL-3.0 (run as a tool, not linked) | – | 2026-12-07 |
| 04 | oasdiff | breaking API change check (`scripts/api-diff.sh`) | pinned image tag | Apache-2.0 | – | 2026-12-07 |
| 06 | GitHub Actions | CI | SaaS | free tier | – | 2026-11-08 |
| 06 | GHCR | image registry | SaaS | free tier | – | 2026-11-08 |
| 06 | Dependabot | dependency updates | SaaS | free | – | 2026-11-08 |
| 06 | Trivy | image scanning | pinned action | Apache-2.0 | – | 2026-11-08 |
| 13 | Claude Code (`CLAUDE.md`, `.claude/`) | AI coding agent, its rules and enforced permissions | latest; settings reviewed yearly | commercial subscription | 0008 | 2026-12-08 |
| 04 | TypeScript, typescript-eslint | frontend language, type check in lint and build | caret range; Dependabot batch (they move together) | Apache-2.0 / MIT | 0009 | 2026-12-08 |
| 04 | openapi-typescript | frontend API types from the OpenAPI schema (`make api-types`) | caret range | MIT | 0009 | 2026-12-08 |
| 08 | Trivy (SBOM, licence check) | CycloneDX bill of materials and library licences, via `scripts/supply-chain.sh` | pinned image (aquasec/trivy) | Apache-2.0 | – | 2026-12-08 |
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

### Managed-stack categories (see ADR-0007, Proposed)

Categories the playbook has no default for. They are only for my own products that meet the
ADR-0007 gate conditions. Pick the vendor per product, trial it, then move the row to the main
table with the ADR number. Vendor and price are deliberately blank: decide them when a
product needs the category, and record the exit path.

| Category | Fills gap for | Selection checks (before adopting) |
|---|---|---|
| Transactional email | Sign-up, reset and notification mail (no entry today) | SPF/DKIM/DMARC supported; bounce and complaint handling; SMTP fallback |
| Product analytics | Usage and funnel data (no entry today) | Self-host option; consent handling; no PII in events |
| Payments | Billing for paid products (no entry today) | Hosted checkout so card data never touches my servers; webhook signature verification; tax handling |
| DNS + CDN | Domains, DDoS protection (certbot covers certs only) | Export of zone records; API for automation |
| Hosted auth (OIDC) | Alternative to Keycloak (ADR-0003) for public products | Standard OIDC so it can be swapped; user export with password hashes |
| Managed Postgres | Alternative to Postgres on the VM | Point-in-time recovery; dump access; region; RLS supported (ADR-0002) |
| Serverless Redis / queue | Alternative to Celery + Redis on the VM | Standard Redis protocol; no per-request pricing surprises |
| Frontend / container hosting | Alternative to Nginx + Compose on a VM | Preview deploys; rollback; logs export; no hard pause on inactivity |
