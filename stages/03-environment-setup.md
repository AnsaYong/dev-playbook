# 03 — Environment setup

**Goal:** any machine goes from `git clone` to running app in under 15 minutes, and dev
matches production closely.

## Default

- Project created from `templates/project` with **copier**.
- Everything runs in **Docker Compose**; local dev uses `compose.dev.yml` overrides
  (bind mounts, Django runserver, Vite dev server).
- Config via **environment variables** only (12-factor). `.env.example` is committed and
  complete; `.env` never is.
- Versions pinned in files the tooling reads: `backend/.python-version`, `frontend/.nvmrc`,
  image tags in compose files.
- `Makefile` is the single entry point: `make up`, `make test`, `make lint`, `make backup`…

## Environments

| Env | Where | Data | Purpose |
|---|---|---|---|
| local | laptop | seed/fake data | development |
| staging | same VM (separate Compose project) or small VM | anonymised copy | verify deploys, migrations |
| production | client/host VM | real | live |

Staging is optional for internal tools; mandatory once an external client is live.

## Checklist

- [ ] `make up` works on a clean clone with only Docker installed
- [ ] `.env.example` lists every variable with a safe dummy value and a comment
- [ ] Demo data for local development: Django ships `make seed` (demo users, development only);
      add your own seed once the project has models, and a demo tenant once it has a tenant model
- [ ] README "Quick start" tested by actually following it
- [ ] Editor config committed (`.editorconfig`), pre-commit installed

## Tools

| Need | Default |
|---|---|
| Scaffolding | copier |
| Containers | Docker Engine + Compose v2 |
| Python deps | pip + `requirements*.txt` (uv as a faster drop-in is fine) |
| JS deps | npm with committed `package-lock.json` |
| Task runner | make |
| Editor | VS Code + Python, ESLint, TypeScript (built in), Docker extensions |
