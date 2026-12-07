# Scripts

Tools that act on the playbook itself. None of them are copied into generated projects.

| Script | What it does | Needs |
|---|---|---|
| `test-template.sh` | Generates one template variant and proves it works end to end | Docker (running) with Compose, Copier, `curl` |
| `drill-incident.sh` | Practice incident: stops the backend of a generated project and times the failure, alert and recovery. Run yearly; see stage 11 | Docker (running) with Compose, Copier, `curl`, Python 3 |
| `check-links.py` | Documentation checks: fails on a broken relative link, then runs `check-glossary.py` | Python 3, Git |
| `check-glossary.py` | Fails if a Markdown file uses an abbreviation that `GLOSSARY.md` does not define | Python 3, Git |
| `build-docs.sh` | Builds the Word and PDF editions | `pandoc` (PDF also needs LibreOffice or XeLaTeX) |

## Where the tests live

| Tests | Location | What they cover |
|---|---|---|
| Template end-to-end | `scripts/test-template.sh` | A generated project as a whole |
| Documentation | `scripts/check-links.py` | Links between playbook files, and abbreviations against the glossary |
| Backend tests | the `tests/` folder of each backend in `templates/project/template/` | Health endpoints, authentication, tenant isolation. **Every generated project gets these** |
| CI | `.github/workflows/template.yml` | Runs the above for all variants |

## When to run what

| You changed... | Run |
|---|---|
| Only Markdown | `python3 scripts/check-links.py` |
| `registers/project-readiness.md` | Also `diff registers/project-readiness.md templates/project/template/docs/READINESS.md` (must be identical) |
| Something under `templates/project/` used by one variant only (for example the Django backend) | `test-template.sh` for the variants it affects |
| A shared template file (Compose, Makefile, `db/`, `scripts/`, Nginx) or `copier.yml` | All eight variants, or open a pull request and let CI do it |

CI runs on every pull request, on every push to `main`, and every Monday to catch upstream
releases that break the template.

## The glossary check

It reads prose only: code blocks and `inline code` are skipped. It detects words written in
capitals and digits (RLS, E2E), not mixed-case ones such as SaaS or vCPU, and it does not
check that a term is spelled out at first use.

When it fails, add the term to `GLOSSARY.md`. Only if the word is not an abbreviation (a file
name, emphasis, a placeholder) add it to `NOT_ABBREVIATIONS` in the script.

## Running the template test

From the playbook repo, with Docker running:

```bash
scripts/test-template.sh <django|fastapi> <multi-tenant: true|false> <keycloak: true|false> [tls: true|false]

# example: Django, multi-tenant, without Keycloak
scripts/test-template.sh django true false
```

It tests the files as they are on disk, so you do not need to commit first.

### All eight variants

Run them one after another. This takes a while, mostly building images the first time.

```bash
for fw in django fastapi; do
  for mt in true false; do
    for kc in true false; do
      scripts/test-template.sh $fw $mt $kc || echo "FAILED: $fw $mt $kc"
    done
  done
done
```

### What one run does

1. Fails if Git ignores a template file, then generates the project into a temporary folder and creates a throwaway `.env`.
2. Runs `make lint` (lint and format check) and `make test` against PostgreSQL 16.
3. Boots the production-like stack, migrates and checks `/health/ready` through Nginx.
   With Keycloak, it also checks that Keycloak answers through Nginx.
4. Checks that the app's database role is not a superuser and cannot create tables.
5. Creates a tenant-scoped table and checks that tenants cannot see each other's rows.
6. Takes a backup, runs the restore test, restores into the live database and re-checks isolation.
7. Checks that `make db-roles` logic hands stray tables to the `migrator` role.
8. Checks that the metrics exporter connects with a statistics-only role.
9. Deploys with `deploy.sh` to an empty stack through a local registry, releases a migration,
   rolls back, then releases a crashing build and checks it is rolled back automatically.
10. Removes the containers, volumes and temporary folder.

A run succeeded if it ends with `PASSED`. On failure, the last `===` line names the step.

Checks 4, 5 and 7 run for every variant, including single-tenant ones, because the roles and
the database behaviour are the same.

### Options

| Variable | Effect |
|---|---|
| `KEEP=1` | Keep the stack and the generated project for debugging; the path is printed at the end |
| `HTTP_PORT=18081` | Use another port (default `18080`) |
| `REGISTRY_PORT=15056` | Port of the throwaway image registry (default `15055`) |

Do not run the same variant twice at once, and give parallel runs different ports.
After a `KEEP=1` run, remove the stack from the printed folder with
`docker compose -f compose.yml --profile tools --profile monitoring down -v`.

### What it does not cover

- `make dev` and the React development server.
- Logging in through a real Keycloak.
- Alerts actually firing and reaching you, and real certificate issuance and renewal (they need
  a public domain).
- node-exporter on macOS: Docker Desktop cannot mount the host root. Linux and CI run it.
- TLS.

## Testing inside a generated project

```bash
make test    # backend tests
make lint    # ruff
```
