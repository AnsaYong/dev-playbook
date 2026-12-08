# 08 — Security

**Goal:** the obvious attacks fail, tenant data never crosses, and I can show a client what
I did.

## Defaults

**Identity & access**
- OIDC via Keycloak for client-facing apps; MFA enforced for admin roles.
- Roles mapped from Keycloak to Django groups and checked in DRF permission classes; in FastAPI, roles are read from the token (`Principal.roles`) and checked in route dependencies you add.
- Separate DB roles: `app` (no superuser, RLS applies), `migrator` (DDL, bypasses RLS so data migrations see every row), `backup` (read-only), `monitor` (statistics only). The superuser is for setup only. Created by `db/roles.sh` in the template.

**Tenant isolation**
- Every tenant-scoped table has `tenant_id` + RLS policy using `current_setting('app.tenant_id')`.
- Django middleware, or the FastAPI session hook, sets `app.tenant_id`; tests prove cross-tenant access fails.

**Secrets**
- `.env` on server with `chmod 600`, owned by deploy user. Never in git, never in images.
- gitleaks in pre-commit and CI.
- Rotate DB and Keycloak admin passwords at handover and yearly.

**Application**
- Django: `SECURE_*` settings on, `DEBUG=False`, `ALLOWED_HOSTS` explicit, CSRF on, secure cookies.
- FastAPI: debug off, explicit allowed hosts (`APP_ALLOWED_HOSTS`), trusted-host middleware, bearer tokens only (no cookies, so no CSRF surface); `python -m app.checks` enforces the config.
- Nginx: HSTS, `X-Content-Type-Options`, `Referrer-Policy`, CSP, `client_max_body_size` set deliberately.
- Rate limit login and upload endpoints (Nginx `limit_req`; plus DRF throttling in Django).
- File uploads: validate type and size; store outside web root; never execute.

**Supply chain**
- pip-audit, npm audit, Trivy image scan in CI; Dependabot weekly.
- Base images rebuilt at least monthly to pick up OS patches.
- **Software bill of materials (SBOM) and licences:** `make sbom` (`scripts/supply-chain.sh`)
  writes a CycloneDX list of everything inside each image to `sbom/`, and checks the licences of
  the application's own libraries. A forbidden licence (for example AGPL) fails CI. A restricted
  one (LGPL, GPL) is listed and gets a written decision in `docs/DEPENDENCIES.md`. CI keeps the
  SBOM of every build, and the release workflow keeps the one for each tag, so when a new
  vulnerability is announced you can answer "are we running it?" by searching a file, not the
  servers. Operating-system packages are left out of the licence check on purpose: every Debian
  or Alpine base is full of GPL, so a check on them would always fail and be ignored. npm
  packages are not checked, because the production frontend image holds only built files.

**Data protection (POPIA)**
- Data classification from stage 01 drives encryption and retention. `docs/PRIVACY.md` lists
  each kind of personal data, how long it is kept and how it is removed.
- Requests from a person (see, correct, delete) are logged and answered within 30 days. The audit
  log refuses edits through a database trigger, so `scripts/privacy.sh` is the one sanctioned way
  to export a person's rows, blank their name and address, or purge old rows. Backups keep an
  erased person for up to 12 months: replay the erasure list after every restore.
- Backups encrypted before leaving the host (restic or `age`).
- Audit log for logins, exports, permission changes: the template ships an append-only table
  (`AuditEvent`; a database trigger refuses updates and deletes) and `record()` to write to it.
  Django records logins, failed logins and group or permission changes by itself; record
  exports and other sensitive actions where they happen. FastAPI has no login of its own, so
  call `record()` where the project authenticates; with Keycloak, also enable its login events.
  The table is operator-facing and not tenant-isolated: never expose it through the API.

The threat model (`docs/THREAT_MODEL.md`, stage 02) lists what each control above is for; update it when a control changes.

## Checklist (pre-go-live)

- [ ] `python manage.py check --deploy` (Django) or `python -m app.checks` (FastAPI) passes clean
- [ ] securityheaders.com / Mozilla Observatory grade ≥ B (public sites)
- [ ] Cross-tenant access tests green
- [ ] No secrets in git history (`gitleaks detect` on full history)
- [ ] Admin MFA on; default passwords changed (Keycloak, Grafana, Postgres)
- [ ] Trivy: no unfixed CRITICAL in images
- [ ] Backups encrypted; key stored separately from backups (password manager)
- [ ] Audit log enabled
- [ ] `make sbom` passes; each restricted licence has a decision in `docs/DEPENDENCIES.md`
- [ ] `docs/PRIVACY.md` filled in; a deletion request rehearsed once, including the audit log
- [ ] Threat model reviewed since the last new entry point or integration

## Tools

Keycloak, gitleaks, pip-audit, npm audit, Trivy, OWASP ZAP baseline scan (before go-live),
Bitwarden/1Password for secrets, restic for encrypted off-site backup.
