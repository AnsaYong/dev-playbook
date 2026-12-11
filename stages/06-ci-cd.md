# 06 — CI/CD

**Goal:** every merge to `main` is tested and produces a deployable, versioned artefact;
deploys are one command and reversible.

## Default pipeline (GitHub Actions, `.github/workflows/ci.yml` in template)

```
push / PR
  ├─ lint      : ruff, eslint, gitleaks
  ├─ backend   : Postgres service → migrations check → pytest + coverage
  ├─ frontend  : npm ci → eslint + tsc, prettier check → build → vitest
  ├─ e2e       : Playwright smoke test against the Compose stack (`make e2e`)
  ├─ api (PRs) : breaking-change check (`make api-diff`) and frontend API types current (`make api-types`)
  └─ security  : pip-audit, npm audit (high+), Trivy image scan, SBOM and licence check (`scripts/supply-chain.sh`)
tag vX.Y.Z on main
  ├─ gate      : refuse unless the commit is on main and its CI run is green
  └─ build & push images → GHCR (tag = version + sha); SBOM kept as a build artifact
```

## Deployment

Client/employer VMs are usually not reachable from GitHub, so the default is
**pull-based deploy**:

1. On the server: `make deploy TAG=v1.4.0` (wraps `scripts/deploy.sh`).
2. Script: pre-deploy backup → pull images → run migrations → `up -d` → health check
   (`HEALTH_TIMEOUT`, default 120 s) → `scripts/verify.sh` (services healthy, ready, disk, backup age)
   → on any failure, roll back to the previous tag automatically. `make verify` runs the same
   checks by hand; `make diagnose` writes a read-only report of the server's state.
3. Previous tag recorded in `.deploy/previous_tag`; `make rollback` restores it. A rollback
   does not run or reverse migrations.

A server that may not reach the registry deploys the same way from a file:
`IMAGES_FILE=… make deploy TAG=…`, with the file made by `scripts/export-images.sh` (tested).

If the server *is* reachable, a manual-approval GitHub Actions job can SSH in and run the
same script. Same script either way — never two deploy paths.

## Releasing

A release is a version tag that reaches production. The checklist lives in the project as
`docs/RELEASING.md` (generated from the template); the steps are:

1. **Before tagging:** CI is green on `main`; `make changelog` shows what is going out; any
   migration is backward compatible with the previous version; the client is not in a busy
   period (see deploy windows below).
2. **Notes:** run `make changelog` (git-cliff, from Conventional Commit messages). Edit the
   output into 3-6 lines a client would understand: what they will notice, what changed for
   them, anything they must do. Commit titles are not release notes.
3. **Tell the client first** for anything they will notice (new screen, changed behaviour,
   downtime): the message below, at least one working day ahead for planned downtime.
4. **Tag and deploy:** `git tag vX.Y.Z && git push --tags`, wait for the release workflow, then
   `make deploy TAG=vX.Y.Z` on the server. Deploy takes a backup first and rolls back by itself
   if the health check or `make verify` fails.
5. **Check:** `make verify`, one real action in the app, the Grafana error rate for 15 minutes.
6. **Close:** tell the client it is done (one line plus the notes); record the tag in the
   project's changelog. If you rolled back, that is an incident of Severity 3 at least: log it.

### Client notice template

> Subject: [Service name] — update [vX.Y.Z] on [date]
>
> On [date] at [time] we will release an update. [Expected downtime: none / about N minutes.]
>
> What you will notice: [one line per visible change].
> What you need to do: [nothing / ...].
>
> If anything looks wrong afterwards, reply to this message or call [number].

**Alternatives.** Feature flags (ship dark, switch on later) and blue-green deploys (two stacks,
switch traffic) reduce release risk further. Both add moving parts a solo operator has to
maintain; adopt a flag only for a change that cannot be rolled back with `make rollback`, and
revisit blue-green when the availability objective in stage 09 cannot be met with a short
restart.

## Rules

- No deploy without green CI on that exact commit. The release workflow enforces this: it
  fails for a tag that is not on `main`, or whose commit has no completed, green CI run.
- Migrations must be backward compatible with the previous app version (enables rollback).
- Deploy windows: avoid Fridays after 14:00 and the day before leave.
- Every production deploy is a git tag; no deploying branches.

## Checklist

- [ ] CI required to pass before merge (branch protection on `main`)
- [ ] Images tagged with version + SHA, pushed to registry
- [ ] Deploy script does backup → migrate → health check → `make verify` → auto-rollback
- [ ] Rollback tested at least once per project
- [ ] Release checklist (`docs/RELEASING.md`) used for each production release; client told before visible changes
- [ ] Dependabot (or Renovate) enabled for pip, npm, Docker, Actions
