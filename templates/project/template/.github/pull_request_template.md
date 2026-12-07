## What and why

<!-- One or two sentences. Link the issue: "Closes #12". -->

## Self-review (tick each, or write why it does not apply)

I read the whole diff on this page, as if someone else had written it.

- [ ] Tests added or updated for the change
- [ ] No secrets, debug prints or commented-out code
- [ ] Migrations are reversible, or the irreversibility is noted here
- [ ] Tenant scoping considered for every new query and table
- [ ] Error paths are handled and logged with context
- [ ] User-facing change is in `CHANGELOG.md` (or this is not user-facing)
- [ ] Public API change: additive only, or this PR title ends the type with `!` (for example `feat!:`) and the deprecation policy in stage 04 is followed
- [ ] New or changed screen: keyboard-only use works and the accessibility check passes (`make e2e`)

## Risky change?

Tick if any applies. A ticked box means: wait a day and re-read, and consider a second pair of eyes (stage 04).

- [ ] Authentication, permissions or tenant isolation
- [ ] A migration that drops or rewrites data
- [ ] Anything that handles money, personal data or file uploads
- [ ] Deploy, backup or restore scripts

## Definition of Done

- [ ] CI is green, and the change is in `main` only through this pull request
- [ ] Acceptance criteria of the linked issue are met and shown (a test, or a screenshot)
- [ ] Docs changed where behaviour changed (`docs/RUNBOOK.md`, `docs/ARCHITECTURE.md`, the brief)
