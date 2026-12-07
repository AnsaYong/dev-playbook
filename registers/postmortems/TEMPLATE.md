# Postmortem: <short title>

Copy this file to `registers/postmortems/YYYY-MM-DD-<slug>.md`. Write it within 3 working days of
resolution (stage 11). Blameless: describe what the system and the process allowed, not who erred.

| | |
|---|---|
| **Date** | YYYY-MM-DD |
| **Project / host** | |
| **Severity** | 1 / 2 (use the table in stage 11) |
| **Detected by** | alert / uptime check / client / me |
| **Time to detect** | failure to first signal |
| **Time to mitigate** | first signal to service restored |
| **Impact** | who and what was affected; any data loss or exposure (yes/no, and how you know) |
| **Client told** | when, and by what means |
| **Personal data involved?** | yes / no. If yes, also fill in the security section of stage 11 |

## Summary

Two or three sentences: what broke, for whom, for how long, and how it was fixed.

## Timeline

Local time. Use real timestamps from logs, chat and the deploy history, not memory.

| Time | Event |
|---|---|
| | |

## Root cause

Ask "why" until you reach something you can change (usually five questions or fewer).
Name the cause of the failure and the cause of any delay in noticing or fixing it.

## What went well

What worked, and should be kept.

## What went badly

Where the system, a document or a habit made it worse or slower.

## Actions

Every action is a GitHub Issue with an owner and a due date, labelled `postmortem`, in the repo
that needs the change (the project, or this playbook). Nothing here is "to consider". Link the
issue; close it when the change is merged. A postmortem with open actions past their due dates
is reviewed at the next quarterly review (stage 11).

| Action | Issue | Due |
|---|---|---|
| | | |

## Playbook changes

Which stage file, template file or ADR changes because of this, if any (see the trigger table in
the root `README.md`). If none, say why.
