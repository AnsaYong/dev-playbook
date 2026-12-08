# ADR-0007: Managed SaaS stack as an alternative runtime for my own products

- **Date:** 2026-11-22
- **Status:** Proposed
- **Applies to:** my own SaaS products only. Never client, employer or on-prem projects.

## Context

ADR-0004 makes Docker Compose on one Ubuntu VM the default, and notes that for my own SaaS
products "a managed Postgres + PaaS may be preferable", with an ADR required. This is that ADR.

The default stack assumes client-owned VMs, no cloud access and data that may not leave the
client's environment. None of that holds for a product I own: the data is mine, the users are
the public, and the main cost is my time as the sole operator. A common pattern for such
products is to compose managed services instead of running them: hosted Postgres with an
auto-generated API, hosted authentication, a frontend host with preview deploys, hosted
email, DNS and CDN, serverless Redis, product analytics and error tracking, and a payments
provider. Several of these have no entry in the playbook (transactional email, product
analytics, payments, DNS/CDN, serverless Redis, hosted auth), so a product that wanted them
would be improvising.

Free tiers and prices change often and are marketing-led. Nothing below depends on a service
staying free.

## Decision

For a product that meets **all** the gate conditions below, the managed stack is an approved
alternative to ADR-0004. It is chosen per product at stage 02 and recorded in that product's
`docs/adr/`. The playbook default is unchanged for everything else.

**Gate conditions (all must hold)**

1. I own the product and its data; no client contract or employer data is involved.
2. No personal data of a regulated category (health, financial, children's) and no
   data-residency requirement that the provider cannot meet.
3. No requirement for on-prem or air-gapped deployment.
4. An exit path exists: data exports in open formats (Postgres dump, S3-compatible files),
   and the code speaks standard protocols (SQL, OIDC, SMTP, Redis) so each service is
   replaceable.

**Role to service category.** Specific vendors are picked per product and listed in
`registers/tool-inventory.md` under Candidates until a product adopts them.

| Role | Playbook default | Managed alternative |
|---|---|---|
| Database | PostgreSQL 16 on the VM | Managed Postgres |
| Auth | Keycloak (ADR-0003) | Hosted OIDC provider |
| Hosting / deploy | Compose on a VM (ADR-0004) | Frontend host with preview deploys; container PaaS for the API |
| Email | none | Transactional email provider (SPF, DKIM, DMARC set up) |
| DNS / CDN | none | Managed DNS with CDN and DDoS protection |
| Queue / cache | Celery + Redis on the VM | Serverless Redis, or a Postgres-backed queue |
| Analytics | none | Product analytics (self-host or SaaS) |
| Errors | Sentry / GlitchTip | Same, unchanged |
| Payments | none | Hosted payments provider (never handle card data myself) |
| Monitoring / backups | Prometheus, Grafana, restic | Provider metrics plus an external uptime check; provider backups plus my own scheduled `pg_dump` kept off the provider |

**Rules that still apply**

* Stage 08 security, stage 10 backup/restore (restore tests included) and stage 11 incident
  handling apply in full. Managed does not mean someone else's problem.
* Multi-tenant products keep tenant isolation in the database (ADR-0002), not only in an
  auth provider's claims.
* Secrets stay in the password manager; no provider keys in the repo (gitleaks stays on).
* Each vendor gets a row in the tool inventory with licence/cost, owner and last-reviewed date.

## Alternatives considered

| Option | Why not |
|---|---|
| Keep ADR-0004 for everything | Right for client work, but a solo operator running Postgres, auth, email delivery and DNS for a public product carries operations that managed services remove cheaply |
| One all-in-one backend platform (database, auth, storage, functions bundled) | Fastest start, but couples four roles to one vendor and its data model; harder to leave. Acceptable only if gate condition 4 is demonstrably met |
| Cloud-native serverless (functions, queues, managed everything on one hyperscaler) | More moving parts, IAM complexity and cost variance than a solo product needs |
| Kubernetes / managed Kubernetes | Same objection as ADR-0004: operational burden without a load that needs it |

## Consequences

- **Good:** less to patch and back up; preview deploys; fast first launch; email, DNS and
  payments done by specialists, which is safer than building them.
- **Bad / costs:** vendor lock-in and price changes; several vendor accounts and DPAs to
  track; outages outside my control; free-tier limits and pauses can surprise a live product;
  playbook scripts (deploy, backup, restore test) need managed-stack variants that do not
  exist yet; local dev parity is weaker than Compose.
- **Open items before this can be Accepted:** a worked example on one real product; managed
  variants of `deploy.sh` and `restore-test.sh`; a decision on whether the template gets a
  `hosting` question or this stays documentation-only.
- **How the trial decides it.** Run one real product on the managed stack for at least three
  months, then answer from evidence: (1) hours spent on operations per month against what the
  default stack cost on a comparable product; (2) total monthly spend against a VM plus my time;
  (3) the exit test: restore the data and run the product somewhere else from the exports alone,
  and time it; (4) any outage or limit that hurt users. Accept if the first three beat the default
  and the fourth did not hurt; otherwise reject and keep ADR-0004 only. Either result is recorded
  by changing the Status line.
- **Revisit when:** a product handles regulated data or its first enterprise customer asks
  for data residency or on-prem (move that product back to ADR-0004); monthly managed spend
  exceeds the cost of a VM plus my time to run it; or a provider's terms or pricing change
  materially.

---
Rules: ADRs are never edited after acceptance except to change Status. To change a decision,
write a new ADR that supersedes this one.
