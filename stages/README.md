# Stages

The playbook's actual guidance, one file per step of a project's life, from first idea to
handover. This is where the "what do I do by default, and why" lives. The other folders
(`adr/`, `registers/`, `templates/`, `scripts/`) support these files.

## How to use it

- **Starting a project:** read `00` first (its rules win any conflict), then go in order.
- **Mid-project:** jump to the stage you are in, do its checklist.
- **Working with an AI agent:** `13` applies from stage 03 onward, whatever stage you are in.
- **Something went wrong:** find the stage that should have prevented it and change that
  file in the same commit as the incident log entry.

## What each file contains

Every stage opens with a one-line **Goal**, then its defaults and rules, then a
**Checklist** to tick off. Some add a short **Tools** list. Stage-specific extras (the DR
runbook in `10`, the handover pack in `12`) sit under their own headings.

## Where related things live

| If a stage mentions... | Look in |
|---|---|
| A tool or version | `../registers/tool-inventory.md` |
| Why a default was chosen | `../adr/` |
| The pre-go-live checklist, collected | `../registers/project-readiness.md` |
| Config that already implements the default | `../templates/project/` |

Stage numbers are referenced elsewhere (e.g. "(08)" in the readiness checklist), so do not
renumber files.
