# 06 — CI/CD

**Goal:** every merge to `main` is tested and produces a deployable, versioned artefact;
deploys are one command and reversible.

## Default pipeline (GitHub Actions, `.github/workflows/ci.yml` in template)

```
push / PR
  ├─ lint      : ruff, eslint, gitleaks
  ├─ backend   : Postgres service → migrations check → pytest + coverage
  ├─ frontend  : npm ci → eslint, prettier check → build → vitest
  ├─ e2e       : Playwright smoke test against the Compose stack (`make e2e`)
  └─ security  : pip-audit, npm audit (high+), Trivy image scan
tag vX.Y.Z on main
  ├─ gate      : refuse unless the commit is on main and its CI run is green
  └─ build & push images → GHCR (tag = version + sha)
```

## Deployment

Client/employer VMs are usually not reachable from GitHub, so the default is
**pull-based deploy**:

1. On the server: `make deploy TAG=v1.4.0` (wraps `scripts/deploy.sh`).
2. Script: pre-deploy backup → pull images → run migrations → `up -d` → health check
   (`HEALTH_TIMEOUT`, default 120 s) → on failure, roll back to the previous tag automatically.
3. Previous tag recorded in `.deploy/previous_tag`; `make rollback` restores it. A rollback
   does not run or reverse migrations.

If the server *is* reachable, a manual-approval GitHub Actions job can SSH in and run the
same script. Same script either way — never two deploy paths.

## Rules

- No deploy without green CI on that exact commit. The release workflow enforces this: it
  fails for a tag that is not on `main`, or whose commit has no completed, green CI run.
- Migrations must be backward compatible with the previous app version (enables rollback).
- Deploy windows: avoid Fridays after 14:00 and the day before leave.
- Every production deploy is a git tag; no deploying branches.

## Checklist

- [ ] CI required to pass before merge (branch protection on `main`)
- [ ] Images tagged with version + SHA, pushed to registry
- [ ] Deploy script does backup → migrate → health check → auto-rollback
- [ ] Rollback tested at least once per project
- [ ] Dependabot (or Renovate) enabled for pip, npm, Docker, Actions
