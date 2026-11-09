# 11 — Operations & incidents

**Goal:** routine work is scheduled and small; incidents are handled calmly and make the
system better.

## Routine operations calendar

| Frequency | Task | Automated? |
|---|---|---|
| Daily | Backups | yes (cron) |
| Weekly | Restore test; review Dependabot PRs | test yes, review manual |
| Monthly | Rebuild images for OS patches; check disk growth trend; review alerts that fired | partly |
| Quarterly | Host OS update review; access review (who still needs accounts?) | manual |
| Yearly | DR drill; rotate secrets; tool inventory review; renew contracts/certs | manual |

Put the manual items in a calendar with reminders, not in this file only.

## Incident process (solo version)

1. **Acknowledge** — tell the client within 30 min of noticing (template below).
2. **Mitigate first** — rollback, restart, failover. Root cause later.
3. **Communicate** — update every hour until resolved, even if "still working on it".
4. **Resolve & confirm** with the client.
5. **Post-incident review within 3 working days** — blameless, in `registers/incident-log.md`:
   what happened, impact, timeline, root cause, what changes (each change = a commit to the
   playbook or the project).

### Client message template

> Subject: [Service name] — service disruption (investigating)
>
> We are aware that [symptom] since [time]. We are investigating and will update you by
> [time]. Data is [not affected / being verified].

## Severity

| Sev | Definition | Response |
|---|---|---|
| 1 | Service down or data exposure | Drop everything; client notified ≤ 30 min |
| 2 | Major feature broken, workaround exists | Same working day |
| 3 | Minor bug | Next planned release |

## Checklist

- [ ] Runbook has: how to restart, rollback, restore, where logs are, who to call at the client
- [ ] Client knows how to report issues and expected response times (put in contract/SLA)
- [ ] Incident log exists and has been used at least for near-misses
