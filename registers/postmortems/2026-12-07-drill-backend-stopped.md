# Postmortem: practice incident, backend stopped (drill)

This is a **drill**, not a real incident: the first run of `scripts/drill-incident.sh django`,
done to prove the Severity 2 path works end to end. No client or data was involved. The times are
measured by the script on a laptop; a server will differ a little.

| | |
|---|---|
| **Date** | 2026-12-07 |
| **Project / host** | Generated Django project (single tenant, no Keycloak, no TLS) on a local Docker stack with the monitoring profile |
| **Severity** | 2 (a major feature is broken: the whole site, in this case) |
| **Detected by** | Prometheus alert `BackendDown`; the site itself was failing from +11 s |
| **Time to detect** | 162 s to the alert in Prometheus and Alertmanager |
| **Time to mitigate** | 6 s after the runbook command (168 s from the failure) |
| **Impact** | `/health/ready` answered 502 for 157 s. No data affected |
| **Client told** | Not applicable (drill). The stage 11 message was not sent to anyone |
| **Personal data involved?** | No |

## Summary

The backend container was stopped and nothing restarted it. Nginx answered 502 within 11 s.
`BackendDown` went pending at +44 s, fired at +162 s and reached Alertmanager at once. The
runbook's recovery command (`docker compose up -d backend`) restored service in 6 s and the alert
cleared at +194 s.

## Timeline

Seconds from the failure, from the script's own output.

| Seconds from failure | Event |
|---|---|
| +0 | Failure injected: backend container stopped, nothing restarts it |
| +11 | Site visibly failing: `/health/ready` answers 502 |
| +44 | Prometheus: `BackendDown` pending (condition true, waiting out its 2 minutes) |
| +162 | Prometheus: `BackendDown` firing. Alertmanager has the alert |
| +162 | Recovery command from the runbook: `docker compose up -d backend` |
| +168 | Site ready again: `/health/ready` answers 200 |
| +194 | Alert resolved in Prometheus and Alertmanager |

## Root cause

Cause of the outage: a deliberate stop. A container that is stopped by hand, unlike one that
crashes, is not restarted by `restart: unless-stopped`.

Cause of the 151 s between the site failing and the alert: the rule waits 2 minutes (`for: 2m`)
and Prometheus scrapes every 30 s. That is within the 5-minute detection target in stage 00.

Cause of the biggest gap found: **Alertmanager has no receiver configured** in the template (the
email and Telegram sections are comments), so the alert reached Alertmanager and went nowhere. In
a real incident nobody would have been told by this path. The external uptime check, the planned
primary detector, was not part of this drill.

## What went well

- The failure was visible within 11 s and the alert fired well inside the 5-minute target.
- The runbook command was enough: no diagnosis needed, recovery took 6 s.
- The alert cleared by itself after recovery, so there is nothing to tidy up.

## What went badly

- Delivery was never tested: the drill stops at Alertmanager. The stage 09 checklist item "alert
  test performed" could be ticked without a message ever arriving.
- The placeholder receiver is silent. Nothing in the generated project, the deploy script or the
  readiness checklist fails while it is unfilled.
- The drill covers one failure (a stopped backend). A crash loop, a full disk and a bad release
  each take a different path.

## Actions

Each is a GitHub Issue labelled `postmortem` in this repo, with these due dates.

| Action | Issue | Due |
|---|---|---|
| Readiness item must say the receiver is filled in and a test alert was *delivered*, not only that an alert test was done (done in this change) | this commit | 2026-12-07 |
| Make the silent placeholder loud: the deploy script and `make monitoring` warn while `alertmanager.yml` has no active receiver | #5 | 2026-12-21 |
| Extend the drill with a delivery check: a local webhook receiver that must see the alert | #6 | 2027-01-18 |
| Add the crash-loop and full-disk scenarios to the drill | #7 | 2027-02-15 |

## Where the commands are

The git and GitHub commands for shipping this change (commit, push, open the pull request, watch
CI, read a failed job's log, create the follow-up issues) are in the maintainer's own cheatsheet,
`personal/useful-git-commands/git-cheatsheet.md`, under "Ship a branch". That folder is
git-ignored, so the file exists on the maintainer's machine only.

## Playbook changes

- `stages/11-operations-incidents.md`: postmortem process, breach steps and the yearly drill.
- `stages/09-observability.md`: the "alert test" item now requires delivery.
- `registers/project-readiness.md` (and the template copy): receiver and delivered test alert.
