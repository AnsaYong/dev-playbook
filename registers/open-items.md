# Open items

What the playbook still owes itself. This replaces the old roadmap, whose phases 0 to 5 are
finished. An item stays here until it is done, then it is deleted (git keeps the history).
Actions from incidents are GitHub Issues, not rows here.

## Needs a real product (cannot be settled by tests)

| Item | What to do | Done when |
|---|---|---|
| Real-project trial | Pick one real project and take it through the playbook, from stage 01. Keep a list of every step that did not work as written, and turn each into a commit to a stage, the template or an ADR. | The project is live, its readiness list is ticked or has dated exceptions, and the list of problems is fixed in the playbook |
| Managed stack ([ADR-0007](../adr/0007-managed-saas-stack-for-own-products.md)) | Pick one product of mine that meets the ADR's four gate conditions and run it on the managed stack for about three months. | The ADR's "How the trial decides it" is answered with evidence, and its Status is changed to Accepted or Rejected |

## Decisions waiting for a trigger

| Item | Reconsider when | What it would take |
|---|---|---|
| Dev container option in the template | A second developer joins, a client handover needs one, or an agent incident shows the permission rules in `.claude/settings.json` are not enough ([stage 13](../stages/13-ai-assisted-engineering.md)) | A `use_devcontainer` Copier question (off by default), a test step that parses the file and builds the image, a stage 03 section, a tool-inventory row and an ADR |

## Server runbook: what is still to build

[ADR-0010](../adr/0010-server-runbook-in-the-project.md) put the guide in the template. The scripts
that automate it are built in order, each with its own tests:

| Item | What to do | Done when |
|---|---|---|
| Phase 3: host scripts, drill | `runbook/host-setup.sh` and `runbook/firewall.sh` are built and their logic is tested in CI (shellcheck; a container run; `ufw` replaced by a recorder). `ufw` and `systemd` do not run in a container, so the real effect is unproved | A disaster-recovery drill on a real server has used them, and the date is in `docs/RUNBOOK.md` |

## Known gaps in what the playbook's own CI proves

These were built and tested as far as the playbook's CI can reach. Close one when a real project
exercises it, and say so in the commit.

| Gap | Why it is open |
|---|---|
| Issuing and renewing a real certificate | Needs a public domain; CI only runs `certbot renew --dry-run` against a temporary certificate |
| The generated project's own workflows (`ci.yml` e2e and `api` jobs, the release gate and SBOM step) | The playbook's CI runs their commands, not the workflows on GitHub |
| Message delivery for alerts (email, Telegram) and the external uptime check | The drill proves the alert reaches Alertmanager; the receiver is a placeholder (issues #5 and #6) |
| The practice incident on FastAPI, and other incident shapes | Run once, on Django, with one scenario (issue #7) |
| The *Bug or support request* and *User story* issue forms | Rendered, but never parsed by GitHub |
| Licences of npm packages | The production frontend image holds only built files, so the check sees nothing there |
| Deleting a person's product data | Depends on the project's tables; the template only handles the audit log |
| The starter load test covers the home page and health check only | The API is rate limited to 20 requests per second per address; each project adds its own journeys |
| node-exporter on Docker Desktop for Mac | Cannot run there; CI runs it |
| The dev frontend still runs as root | It uses a named volume for `node_modules` |
| The agent files (`CLAUDE.md`, `.claude/commands`, `settings.json`) have never been used in a live session on a generated project | The playbook's CI checks that they render, parse and name only real files; whether the rules and commands work well is learned in the real-project trial |
| `make check-agent` checks that references exist, not that a rule is right or enforced | A reviewer still reads each "Never" rule and its enforcement |
| The committed `schema.d.ts` is generated once per framework | It matched on Django with tenancy and FastAPI with Keycloak; if another option ever changes the API, `make api-types` shows it in that variant's CI |
| The Playwright image tag must match the `@playwright/test` version | Bumped by hand; a mismatch fails the e2e job |
