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

## Questions asked

| Question | Effect |
|---|---|
| `project_name`, `project_slug`, `description`, `author_name` | Names and docs headers; the slug names containers, images and paths |
| `github_owner` | Where release images are pushed (GHCR) |
| `domain` | Production hostname used in allowed hosts, Nginx and the runbook |
| `multi_tenant` | Adds the row-level-security tenancy middleware and its tests |
| `use_keycloak` | Adds Keycloak services, JWT auth code and realm-export folder |

## What a generated project contains

Each item implements a stage, so changing a stage default usually means changing the file here.

| Area | Included | Stage |
|---|---|---|
| App | Django/DRF backend with health endpoints, React/Vite frontend | 02, 04 |
| Environment | Compose files (prod-like and dev), `.env.example`, `Makefile` | 03 |
| Quality | Pre-commit hooks, backend tests, linting config | 04, 05 |
| CI/CD | CI and release workflows, Dependabot, deploy script with automatic rollback | 06 |
| Runtime | Nginx config, Compose services with healthchecks | 07 |
| Security | Security settings, tenancy isolation, optional Keycloak, secret scanning | 08 |
| Monitoring | Prometheus, Alertmanager, Grafana, alert rules (opt-in `monitoring` profile) | 09 |
| Backups | Backup, restore and automated restore-test scripts, optional restic off-site copy | 10 |
| Docs | Architecture, runbook, readiness checklist, ADR folder, changelog | 01, 11, 12 |

## Changing the template

1. Edit the file under `template/` (or `copier.yml`).
2. Generate a throwaway project from your working copy, then run `make dev` and `make test` in it.
3. Update the matching stage file, ADR or register in the same commit.
4. Commit. Existing projects pick it up with `copier update`.

`docs/READINESS.md` in the template must stay identical to
`../../registers/project-readiness.md`.
