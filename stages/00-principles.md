# 00 — Principles

These override everything else in the playbook when they conflict.

1. **Boring by default.** Use proven tools I already know. New tech needs an ADR that names
   what it replaces and what it costs me to maintain alone.
2. **One way to do each thing across ventures.** Every divergence between projects is a
   second thing to patch, monitor and remember. Consistency beats local optimality.
3. **If it isn't automated, it isn't done.** Deploys, backups, restore tests, dependency
   updates, cert renewal. Manual steps get forgotten exactly when I'm busiest.
4. **An untested backup is not a backup.** Restores are tested on a schedule, automatically.
5. **Design for me being unavailable.** Leave, illness, a client call. The system must keep
   running and someone else must be able to follow the runbook.
6. **Fail loudly, recover quietly.** Alerts for user-visible failure; self-healing
   (restart policies, retries) for transient failure.
7. **Security is a default, not a phase.** Least privilege, secrets out of git, patched
   images, tenant isolation enforced in the database, not just the app.
8. **Write down decisions, not activity.** ADRs over status notes.
9. **Small, reversible changes.** Short-lived branches, migrations that can roll back,
   deploys tagged so the previous version is one command away.
10. **Own the data, rent the compute.** Data formats and backups must be portable. Any host
    should be replaceable within a day.

## Resilience definition (what "done" means for a client-facing system)

| Property | Minimum bar |
|---|---|
| Recovery Point Objective (RPO) | ≤ 24 h (daily backup); ≤ 1 h for systems with frequent writes |
| Recovery Time Objective (RTO) | ≤ 4 h to restore on a fresh host from runbook |
| Availability target | 99.5 % monthly (≈ 3.6 h downtime) unless contract says otherwise; tracked as an objective with an error budget (stage 09) |
| Detection | I am alerted within 5 min of the site being down |
| Restore test | Automated, at least weekly, result visible on a dashboard |
| Bus factor | Runbook lets a competent stranger redeploy from scratch |
