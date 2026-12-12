# Scripts

Tools that act on the playbook itself. None of them are copied into generated projects.

| Script | What it does | Needs |
|---|---|---|
| `test-template.sh` | Generates one template variant and proves it works end to end | Docker (running) with Compose, Copier, `curl` |
| `drill-incident.sh` | Practice incident: stops the backend of a generated project and times the failure, alert and recovery. Run yearly; see stage 11 | Docker (running) with Compose, Copier, `curl`, Python 3 |
| `check-links.py` | Documentation checks: fails on a broken relative link, then runs `check-glossary.py` | Python 3, Git |
| `check-glossary.py` | Fails if a Markdown file uses an abbreviation that `GLOSSARY.md` does not define | Python 3, Git |
| `check-mermaid.mjs` | Parses every Mermaid block in the given Markdown files; run by `test-template.sh` inside a Node container | Docker (it runs under `test-template.sh`, not by hand) |
| `build-docs.sh` | Builds the Word and PDF editions. Pandoc does not draw Mermaid, so a diagram would come out as code: the playbook's own files avoid Mermaid | `pandoc` (PDF also needs LibreOffice or XeLaTeX) |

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
| A shared template file (Compose, Makefile, `db/`, `scripts/`, Nginx) or `copier.yml` | All variants, or open a pull request and let CI do it |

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

### All eight variants (and TLS)

Run them one after another. This takes a while, mostly building images the first time. CI adds a ninth run with TLS: `scripts/test-template.sh django true false true`.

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

Each step prints a `===` line with its name. In order:

1. **Render:** fails if Git ignores a template file, then generates the project into a temporary
   folder and creates a throwaway `.env`.
2. **Documents and agent files:** every Mermaid diagram in the generated docs parses, and a broken one is caught; `make check-agent` passes, and a stale reference is caught; every
   file in the operational folders (`scripts/`, `monitoring/`, `nginx/`, `.github/`, `.claude/`,
   `runbook/`) is named in the README that covers it.
3. **Server runbook and host scripts:** the paths the runbook documents agree with the scripts; the
   log rotation rule is read by the real `logrotate`; `shellcheck` is clean on the host scripts;
   `host-setup.sh` is idempotent and refuses to lock you out, and `firewall.sh` validates and checks
   (in an Ubuntu container, with `ufw` replaced by a recorder).
4. **Lint, tests, frontend:** `make lint` and `make test` against PostgreSQL 16; the frontend installs
   from its lockfile; the API compatibility check and the generated TypeScript types behave.
5. **Boot the production-like stack:** migrate, check `/health/ready` through Nginx (and Keycloak
   when enabled); the app's database role is not a superuser and cannot bypass row-level security.
6. **Load, supply chain, privacy:** the k6 budget, SBOMs and the licence check, and the audit-row
   export, erase and purge.
7. **Monitoring:** exporters connect, targets are scraped, rules evaluate, the dashboard's queries run.
8. **Tenants, backups, roles:** tenants cannot see each other's rows; backup, restore test and a live
   restore; a dump that fails for a moment is retried; stray tables go to the `migrator` role.
9. **Deploy:** `deploy.sh` to an empty stack through a local registry, a release with a migration,
   a rollback, and a crashing release that is rolled back automatically.
10. **Operate:** `make verify` passes on a healthy stack and fails on a broken one; the diagnose
    report hides secrets; a release is deployed from an image file with the registry stopped,
    a bad checksum is refused, and rollback works offline.
11. Removes the containers, volumes and temporary folder.

A run succeeded if it ends with `PASSED`. On failure, the last `===` line names the step.

Steps in item 5 run for every variant, including single-tenant ones, because the roles and the
database behaviour are the same.

### Options

| Variable | Effect |
|---|---|
| `P95_MS=2000` | Latency budget of the load test in milliseconds (default `500`, which CI uses). Raise it only on a busy laptop |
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
- TLS (unless the fourth argument is `true`).
- The host scripts' real effect: `ufw` and `systemd` do not run in a container, so `runbook/host-setup.sh`
  and `runbook/firewall.sh` are proved only by a disaster-recovery drill on a real server.

## Testing inside a generated project

```bash
make test    # backend tests
make lint    # ruff
```
