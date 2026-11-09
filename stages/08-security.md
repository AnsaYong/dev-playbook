# 08 — Security

**Goal:** the obvious attacks fail, tenant data never crosses, and I can show a client what
I did.

## Defaults

**Identity & access**
- OIDC via Keycloak for client-facing apps; MFA enforced for admin roles.
- Roles mapped from Keycloak to Django groups; permissions checked in DRF permission classes.
- Separate DB roles: `app` (no superuser, RLS applies), `migrator` (DDL), `backup` (read-only).

**Tenant isolation**
- Every tenant-scoped table has `tenant_id` + RLS policy using `current_setting('app.tenant_id')`.
- Middleware sets `app.tenant_id` per request; tests prove cross-tenant access fails.

**Secrets**
- `.env` on server with `chmod 600`, owned by deploy user. Never in git, never in images.
- gitleaks in pre-commit and CI.
- Rotate DB and Keycloak admin passwords at handover and yearly.

**Application**
- Django: `SECURE_*` settings on, `DEBUG=False`, `ALLOWED_HOSTS` explicit, CSRF on, secure cookies.
- Nginx: HSTS, `X-Content-Type-Options`, `Referrer-Policy`, CSP, `client_max_body_size` set deliberately.
- Rate limit login and upload endpoints (Nginx `limit_req` + DRF throttling).
- File uploads: validate type and size; store outside web root; never execute.

**Supply chain**
- pip-audit, npm audit, Trivy image scan in CI; Dependabot weekly.
- Base images rebuilt at least monthly to pick up OS patches.

**Data protection (POPIA)**
- Data classification from stage 01 drives encryption and retention.
- Backups encrypted before leaving the host (restic or `age`).
- Audit log for logins, exports, permission changes (append-only table).

## Checklist (pre-go-live)

- [ ] `python manage.py check --deploy` passes clean
- [ ] securityheaders.com / Mozilla Observatory grade ≥ B (public sites)
- [ ] Cross-tenant access tests green
- [ ] No secrets in git history (`gitleaks detect` on full history)
- [ ] Admin MFA on; default passwords changed (Keycloak, Grafana, Postgres)
- [ ] Trivy: no unfixed CRITICAL in images
- [ ] Backups encrypted; key stored separately from backups (password manager)
- [ ] Audit log enabled

## Tools

Keycloak, gitleaks, pip-audit, npm audit, Trivy, OWASP ZAP baseline scan (before go-live),
Bitwarden/1Password for secrets, restic for encrypted off-site backup.
