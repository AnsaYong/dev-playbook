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
5. **Postmortem within 3 working days** for Severity 1 and 2: copy
   `registers/postmortems/TEMPLATE.md` to `registers/postmortems/YYYY-MM-DD-<slug>.md`. It is
   blameless and built from real timestamps (logs, chat, `.deploy/history.log`), with a
   timeline, root cause and what went well and badly.
   - **Every action is a GitHub Issue** with an owner and a due date, labelled `postmortem`,
     in the repo that needs the change. "Consider" is not an action.
   - Each playbook or template change is a commit that links the postmortem.
   - Severity 3 incidents and near-misses get a short entry in `registers/incident-log.md`
     instead.
6. **Review open actions** at the quarterly review. A postmortem is closed when its issues are.

Practice before you need it: `scripts/drill-incident.sh` stops the backend on a production-like
stack and records how long the site, the alert and the recovery take. Run it yearly with the DR
drill, and after any change to the alert rules, then write the result up with the postmortem
template. The first run is [the 2026-12-07 postmortem](../registers/postmortems/2026-12-07-drill-backend-stopped.md).

### Client message template

> Subject: [Service name] — service disruption (investigating)
>
> We are aware that [symptom] since [time]. We are investigating and will update you by
> [time]. Data is [not affected / being verified].

## Security incident (suspected breach)

A security incident is any suspected unauthorised access to, loss of, or change to the system or
its data: leaked credentials, a compromised host, a vulnerable component being exploited,
ransomware, a lost laptop with access, data sent to the wrong person. It is **Severity 1** until
you know personal data was not involved.

Do these in order. Write the time next to each step as you do it; that becomes the postmortem
timeline.

1. **Contain first, keep evidence.** Do not wipe anything yet.
   - Rotate the leaked or suspect credential: `.env` secrets, Keycloak admin, the GitHub token,
     the registry token, SSH keys. Revoke sessions (Keycloak: log out all users).
   - If the host is compromised: cut it off (firewall deny-all except your own IP) instead of
     deleting it. Snapshot the disk if the host allows it.
   - Copy logs off the host before restarting anything:
     `docker compose logs --no-color > incident-logs.txt`, the Nginx access log, `auth.log`,
     and the audit table (`core_auditevent` in Django, `audit_event` in FastAPI; order by `created_at`).
2. **Decide what was exposed.** Use the data classification from stage 01 and the audit log
   (stage 08). Answer in writing: which personal data, how many people, which time window,
   and how you know. If you cannot tell, treat it as exposed.
3. **Tell the client the same day** (clock starts at discovery). You are normally the operator
   (processor) and the client is the responsible party, so the client decides on notification,
   but only if you tell them promptly. Use the message below.
4. **POPIA notification (South Africa).** Section 22 of POPIA requires the responsible party to
   notify the Information Regulator and the affected people as soon as reasonably possible after
   discovering that personal information was accessed or acquired by an unauthorised person.
   An operator must notify the responsible party immediately. Provide the client what they need
   to file: what happened, what data and how many people, when, what you have done, and what
   the affected people should do (for example change passwords). The Regulator publishes a
   notification form on its website; the client files it. This is guidance, not legal advice:
   for anything beyond a small contained event, say so to the client and suggest their lawyer.
5. **Eradicate and recover.** Rebuild a compromised host from the runbook's disaster-recovery
   steps, not by cleaning it. Restore data from a backup taken *before* the compromise, then
   re-apply later changes by hand if needed. Patch the hole that was used.
6. **Postmortem** as for any Severity 1, plus: what was exposed, how it was found, when the
   client and (through them) the Regulator were told.

### Security message to the client

> Subject: [Service name] — security incident (urgent)
>
> At [time] we discovered [what: for example "an unauthorised login to the admin account"].
> We have [contained it by ...]. At this point [personal data may / may not] have been accessed:
> [what we know and how many people]. We are still establishing [what we do not know yet] and
> will update you by [time]. You may have a duty to notify the Information Regulator and the
> affected people under section 22 of POPIA; we will give you everything you need for that.

### Patch deadlines by severity

Applies to vulnerabilities reported by Dependabot, pip-audit, npm audit, Trivy or a vendor. Severity
is the scanner's CVSS rating, raised one level if the fix is known to be exploited in the wild.
The clock starts when the advisory reaches you (the weekly Dependabot review is the latest check).

| Severity | Deploy a fix within | If you cannot |
|---|---|---|
| Critical | 48 hours | Mitigate now (disable the feature, block the path in Nginx); record in `docs/RISKS.md` |
| High | 7 days | Same, and tell the client |
| Medium | 30 days | Record in `docs/RISKS.md` with a date |
| Low | Next planned release | None needed |

## Severity

| Sev | Definition | Response |
|---|---|---|
| 1 | Service down or data exposure | Drop everything; client notified ≤ 30 min |
| 2 | Major feature broken, workaround exists | Same working day |
| 3 | Minor bug | Next planned release |

## Support and feedback

Agree this with the client before go-live and write it in `docs/SUPPORT.md`:

- **One intake channel.** Whatever arrives by phone or chat becomes a GitHub Issue the same day
  (the *Bug or support request* form), and the person gets the issue number.
- **A triage rhythm.** Once each working day at a fixed time: read what is new, give it a
  severity and a label (`bug`, `question`, `feedback`), answer or acknowledge. Weekly: look at what
  is older than a week. Monthly: read the `feedback` issues together and choose at most three.
- **Response times by severity**, the same as above, written into the contract.
- **User documentation in the repo**: how to sign in, the five most common tasks, who to
  contact and what to include. When a question arrives a third time, write it down and answer
  with a link.
- **Feedback is not a promise.** Thank the person, say what happens next, queue it as a story.

## Checklist

- [ ] `docs/SUPPORT.md` filled in: one intake channel, daily triage, user documentation exists
- [ ] Runbook has: how to restart, rollback, restore, where logs are, who to call at the client (`docs/RUNBOOK.md`, and the server detail in `runbook/`)
- [ ] Client knows how to report issues and expected response times (put in contract/SLA)
- [ ] Postmortem template used for any Severity 1 or 2; its actions are GitHub Issues with due dates
- [ ] Security incident steps and the POPIA contact path are in the project runbook
- [ ] Incident log exists and has been used at least for near-misses
- [ ] Practice incident (`scripts/drill-incident.sh`) run in the last 12 months
