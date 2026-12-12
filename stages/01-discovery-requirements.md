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

## Planning and estimation

Estimates of software are unreliable, and a solo operator has no team average to hide behind. Plan
with **appetite** instead: decide how much time an outcome is worth, then shape the work to fit.

- **Milestones:** three to five, each a demonstrable outcome the client can use, with an
  appetite in weeks. They live in the brief (`docs/BRIEF.md`, "Milestones") and as GitHub milestones.
- **Stories:** one GitHub Issue each (the template asks for the story, acceptance criteria and
  appetite). The largest allowed appetite is 3 days; a bigger story is split before it starts.
- **When it will not fit:** cut scope, do not extend time. Look at the issue at half its
  appetite: if less than half the acceptance criteria are met, cut now.
- **Definition of Ready** (before starting): acceptance criteria checkable; appetite set and at
  most 3 days; data and tenancy impact known; any screen sketched; no blocking questions.
- **Definition of Done** (before closing): the pull request template's list: CI green, acceptance
  criteria shown, docs changed where behaviour changed, self-review done.
- **Cadence:** a weekly 30-minute look at the board and the milestone's remaining appetite; no
  ceremonies.

**Alternatives.** Scrum sprints suit a team that needs a shared rhythm; for one person they add
overhead. Kanban with a work-in-progress limit of two is a fair alternative when the work is
mostly support requests rather than a build.

## UX and accessibility

- **Wireframes before build.** For each screen that is new, draw it first (paper and a photo,
  Excalidraw, or Figma) and link it in the story. It is the cheapest time to find that a flow is
  wrong. Skip it only for a change to text or a single field.
- **Standard:** WCAG 2.2 level AA unless the contract says otherwise, which is also what public
  sector and many corporate clients ask for.
- **Checked three ways:** (1) the axe check inside the Playwright test (`make e2e`) fails on
  detectable violations such as missing labels or poor contrast; (2) a keyboard-only walk through
  each new screen (can you reach and operate everything with Tab, Enter and Space, and see where
  the focus is?); (3) before go-live, one pass with a screen reader on the main journey.
  Automated tools find only part of the problems, so (2) and (3) are not optional.
- **Alternative:** Lighthouse's accessibility score in the browser is quicker but shallower; use
  it only as a sanity check.

## Why

Solo work fails mostly from building the wrong thing or scope creep, not from bad code.
NFRs drive architecture; discovering "must run on the client's
VM with no internet" in week six is expensive.

## Privacy

Decide at the start, because it shapes the data model. Fill in `docs/PRIVACY.md` in the project:

- **Who is responsible.** For client work the client usually decides why data is kept (the
  "responsible party") and I am the operator who runs it for them; requests from people go to
  the client first. For my own product I am both.
- **A retention period for every kind of personal data**, written next to the reason for keeping
  it. "Forever" needs a reason. The template's audit log, logs and backups are already listed.
- **A way to answer a request** to see, correct or delete someone's data, with a 30-day target.
  Rehearse a deletion once before go-live; the audit log and backups are the parts people forget.
- **Collect less.** Every field you do not collect is one you never have to protect, export or erase.

This is guidance, not legal advice. A client's information officer or a lawyer decides anything
that is a legal judgement.

## Deviate when

- Internal prototype < 2 weeks with no external user: a README paragraph is enough.

## Checklist

- [ ] Brief written and agreed (email confirmation counts)
- [ ] Success metric is measurable (e.g. "TAT per sample visible within 1 day", not "better tracking")
- [ ] Data classification done: public / internal / confidential / personal (POPIA)
- [ ] `docs/PRIVACY.md` started: who is responsible, retention period for each kind of personal data
- [ ] Tenancy model decided: single-tenant, multi-tenant shared DB, or DB-per-tenant
- [ ] Hosting constraint known: who owns the server, network access, backups location
- [ ] RPO/RTO and availability agreed (default from `00-principles.md` if unstated)
- [ ] Out-of-scope list written
- [ ] Milestones with appetites in the brief; stories use the issue template (Definition of Ready)
- [ ] Wireframes drawn for the main screens; accessibility standard (default WCAG 2.2 AA) stated
- [ ] For a product idea: evidence of demand (paying pilot, LOI, or ≥ 5 validated interviews)

## Tools

| Need | Default |
|---|---|
| Brief, requirements | Markdown in repo |
| Backlog | GitHub Issues + Projects board |
| Diagrams | Mermaid in Markdown (how, and starters: the project's `docs/DIAGRAMS.md`); Excalidraw for whiteboarding |
