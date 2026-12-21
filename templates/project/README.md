# Project template

The Copier template that generates a new, playbook-compliant project. Run it from
anywhere, writing to a folder outside this repo:

```bash
copier copy --trust /path/to/dev-playbook/templates/project ./my-new-project
```

Then follow step 4 onward of the root `README.md` ("Building a project from start to
finish"). Generated projects get their own `README.md` and `docs/RUNBOOK.md` for day-to-day use.

## Layout

| Path | Role |
|---|---|
| `copier.yml` | The questions Copier asks, their defaults, and the message shown afterwards. Start here to add or change a question. |
| `template/` | The files that get copied. Only this folder is rendered; this README is not part of the output. |

Inside `template/`, a `.jinja` suffix means the file is rendered with your answers (the
suffix is removed in the output). A filename wrapped in a condition, such as
`{% if use_keycloak %}keycloak{% endif %}`, is created only when that answer is yes.

## Two backends, one template

`backend_framework` chooses **Django + DRF** (default) or **FastAPI + SQLAlchemy + Alembic**
(ADR-0006; criteria in `stages/02-architecture-design.md`). Everything outside `backend/` is
shared. Copier computes a hidden `use_fastapi` flag from the answer, and two folders in
`template/` both render to `backend/`, only one of them non-empty:

| Source folder | Rendered when |
|---|---|
| `template/{% if not use_fastapi %}backend{% endif %}/` | Django |
| `template/{% if use_fastapi %}backend{% endif %}/` | FastAPI |

Both backends must honour this contract, because the shared files depend on it:

- `dev` and `prod` Docker targets; the app listens on port 8000.
- `/health/live` and `/health/ready` (JSON, 503 when not ready), `/metrics`, API under `/api/v1/`, docs under `/api/docs`.
- Configuration from environment variables; the database from the `POSTGRES_*` variables.
- A migrate command (`manage.py migrate` or `alembic upgrade head`), wrapped by the one-off
  `migrate` service, and a migrations table (`django_migrations` or `alembic_version`) used by
  `restore-test.sh`.
- The app connects as a restricted database role (`db/roles.sh`); with multi-tenancy,
  `/health/ready` returns 503 if that role can bypass row-level security.
- `requirements.txt` and `requirements-dev.txt` with `pytest`, `ruff` and `pip-audit`.

Shared files that differ by framework are `.jinja` files with an `{% if use_fastapi %}` branch:
`Makefile`, `compose.dev.yml`, `scripts/deploy.sh`, `scripts/restore-test.sh`,
`monitoring/alerts.yml`, `nginx/default.conf`, `.env.example`, `.github/workflows/ci.yml`, `README.md`
and `docs/ARCHITECTURE.md`. `ci.yml` wraps its GitHub `${{ }}` expressions in `{% raw %}`
blocks, so keep that when editing it.

## Questions asked

| Question | Effect |
|---|---|
| `project_name`, `project_slug`, `description`, `author_name` | Names and docs headers; the slug names containers, images and paths |
| `github_owner` | Where release images are pushed (GHCR) |
| `domain` | Production hostname used in allowed hosts, Nginx and the runbook |
| `backend_framework` | `django` (default) or `fastapi`; picks the `backend/` folder and the framework-specific branches in shared files |
| `multi_tenant` | Adds the row-level-security tenancy hook (Django middleware or FastAPI session hook) and its tests |
| `use_keycloak` | Adds Keycloak services, JWT auth code (`oidc.py` or `security.py`) and realm-export folder |
| `use_tls` | Nginx serves HTTPS with Let's Encrypt certificates (certbot service, renewal, `scripts/tls-init.sh`, expiry alert). Choose no when TLS is handled in front of the project |

## What a generated project contains

Each item implements a stage, so changing a stage default usually means changing the file here.

| Area | Included | Stage |
|---|---|---|
| App | Django/DRF or FastAPI backend with health endpoints, React/Vite frontend | 02, 04 |
| Environment | Compose files (prod-like and dev), `.env.example`, `Makefile` | 03 |
| Quality | Pre-commit hooks, backend tests, linting config | 04, 05 |
| CI/CD | CI and release workflows, Dependabot, deploy script with automatic rollback | 06 |
| Runtime | Nginx config, Compose services with healthchecks | 07 |
| Security | Security settings, tenancy isolation, optional Keycloak, secret scanning | 08 |
| Monitoring | Prometheus, Alertmanager, Grafana, alert rules (opt-in `monitoring` profile) | 09 |
| Backups | Backup, restore and automated restore-test scripts, optional restic off-site copy | 10 |
| Server | `runbook/`: host baseline, folder and log layout, certificates, deploy, troubleshooting; `host-setup.sh` and `firewall.sh`; `make verify` and `make diagnose`; deploy from an image file when there is no registry | 06, 07, 09 |
| Agent | `CLAUDE.md` and `.claude/` (settings, context, commands, and empty `rules/`, `skills/` and `agents/` for later) | 13 |
| Docs | Architecture, `DIAGRAMS.md` (how to draw them, tested starters), runbook, readiness checklist, ADR folder, changelog | 01, 02, 11, 12 |

## Changing the template

1. Edit the file under `template/` (or `copier.yml`).
2. Run `scripts/test-template.sh <django|fastapi> <multi_tenant> <use_keycloak>` for the variants
   you touched (needs Docker). CI runs all nine (the eight combinations, plus one with TLS) on every pull request.
3. Update the matching stage file, ADR or register in the same commit, and the README of the folder you touched: the test fails if a file in `scripts/`, `monitoring/`, `nginx/`, `.github/`, `.claude/` or `runbook/` is not named in one.
4. Commit. Existing projects pick it up with `copier update`.

`docs/READINESS.md` in the template must stay identical to
`../../registers/project-readiness.md`.
