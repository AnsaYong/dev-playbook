# ADR-0003: Keycloak (OIDC) for client-facing authentication

- **Date:** 2026-11-08
- **Status:** Accepted
- **Applies to:** projects with external users; internal tools may use Django auth

## Context

External clients need MFA, password reset, possibly SSO with their corporate IdP, and I
must not build or maintain these myself. Often the hosting environment is on-premises
with no guaranteed access to SaaS identity providers.

## Decision

Self-hosted Keycloak, one realm per deployment, OIDC Authorization Code + PKCE for the SPA,
JWT validation in DRF. Roles in Keycloak mapped to Django groups.

## Alternatives considered

| Option | Why not |
|---|---|
| Django auth + django-allauth | Fine for internal tools; MFA/SSO federation is more work |
| Auth0 / Entra ID / Cognito | Recurring cost, data residency questions, needs internet from on-prem hosts |
| Authentik / Zitadel | Credible; less familiar. Revisit if Keycloak becomes too heavy |

## Consequences

- **Good:** MFA, federation, brute-force protection, admin UI for free.
- **Bad:** another stateful service (~1 GB RAM) to back up, patch and secure; realm config should be exported to git.
- **Revisit when:** Keycloak upgrades become a recurring burden, or a client mandates their IdP directly.
