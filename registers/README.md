# Registers

A **register** is a living list you keep up to date, as opposed to a stage (guidance) or an
ADR (a decision frozen in time). This folder holds the playbook's registers: the tool inventory,
the go-live checklist, the open items, and the incident log, postmortems and retro template that feed changes
back into the playbook.

## The registers

| File | Purpose | Update when |
|---|---|---|
| `tool-inventory.md` | The current default tools, their version policy, licence/cost and owning ADR. Also lists candidate tools to trial. Replaces the old Excel workbook. | An ADR adopts, replaces or drops a tool; reviewed each January |
| `project-readiness.md` | Go-live checklist (sections A-D, plus E for handover). Each item cites the stage it comes from. | Whenever a stage checklist changes |
| `incident-log.md` | Short blameless record of Severity 3 incidents and near-misses, newest first. Every entry must end in a concrete change. | After each incident |
| `postmortems/` | One blameless write-up per Severity 1 or 2 incident, from `TEMPLATE.md`. Actions are GitHub Issues with due dates. | Within 3 working days of resolving an incident |
| `open-items.md` | What still needs a real project to settle, and the known gaps in what CI proves. Replaces the old roadmap. | An item is done, or a new gap is found |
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
