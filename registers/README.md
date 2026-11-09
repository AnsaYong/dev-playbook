# Registers

A **register** is a living list you keep up to date, as opposed to a stage (guidance) or an
ADR (a decision frozen in time). This folder holds the playbook's four: the tool inventory,
the go-live checklist, and the incident log and retro template that feed changes back into
the playbook.

## The registers

| File | Purpose | Update when |
|---|---|---|
| `tool-inventory.md` | The current default tools, their version policy, licence/cost and owning ADR. Also lists candidate tools to trial. Replaces the old Excel workbook. | An ADR adopts, replaces or drops a tool; reviewed each January |
| `project-readiness.md` | Go-live checklist (sections A-D, plus E for handover). Each item cites the stage it comes from. | Whenever a stage checklist changes |
| `incident-log.md` | Blameless record of incidents and near-misses, newest first. Every entry must end in a concrete change. | After each incident |
| `retro-template.md` | Template for a retro at project end or major release. | Copy per retro; improve the template as needed |

## How they connect

Incidents and retros are how the playbook learns. Each one ends in a commit to a stage
file, the template or an ADR, and any tool change also updates the tool inventory. See the
root `README.md` for the full trigger-to-action table.

## Using them in a project

- **Readiness:** copy `project-readiness.md` into the project as `docs/READINESS.md`
  (the template already expects this) and tick items off. Record any skipped item in its
  Exceptions table with a reason and date.
- **Incident log and retros:** these stay in this repo, not in the project, because their
  output is playbook changes.
