# 01 — Discovery & requirements

**Goal:** (1) know what problem is worth solving, for whom, and what "working" means, before
writing code; (2) What the system must support (architectural characteristics) and what the
logical components of the system are (behavior).

## Default

- One-page **project brief** (`docs/BRIEF.md` in the project): problem, users, success
  metric, constraints, out-of-scope, who signs off.
- **User stories with acceptance criteria**, kept as GitHub Issues, not a document.
- **Non-functional requirements (NFRs) stated explicitly**: data sensitivity, tenancy,
  Recovery Point/Time Objectives (RPO/RTO), expected users/data volume, hosting constraints
  (client on-prem? Protection of Personal Information Act, POPIA?), integrations.
- For paid work: a written **scope + change process** before starting.

## Why

Solo work fails mostly from building the wrong thing or scope creep, not from bad code.
NFRs drive architecture; discovering "must run on the client's
VM with no internet" in week six is expensive.

## Deviate when

- Internal prototype < 2 weeks with no external user: a README paragraph is enough.

## Checklist

- [ ] Brief written and agreed (email confirmation counts)
- [ ] Success metric is measurable (e.g. "TAT per sample visible within 1 day", not "better tracking")
- [ ] Data classification done: public / internal / confidential / personal (POPIA)
- [ ] Tenancy model decided: single-tenant, multi-tenant shared DB, or DB-per-tenant
- [ ] Hosting constraint known: who owns the server, network access, backups location
- [ ] RPO/RTO and availability agreed (default from `00-principles.md` if unstated)
- [ ] Out-of-scope list written
- [ ] For a product idea: evidence of demand (paying pilot, LOI, or ≥ 5 validated interviews)

## Tools

| Need | Default |
|---|---|
| Brief, requirements | Markdown in repo |
| Backlog | GitHub Issues + Projects board |
| Diagrams | Mermaid in Markdown; Excalidraw for whiteboarding |
