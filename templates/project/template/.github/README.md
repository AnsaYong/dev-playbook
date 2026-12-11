# `.github/`

What GitHub runs and shows for this repository.

| Path | Role |
|---|---|
| `workflows/ci.yml` | On every pull request and push to `main`: lint, backend tests, frontend build and tests, API compatibility, image build and scan. A merge needs it green. |
| `workflows/release.yml` | On a pushed tag such as `v1.4.0`: build and push the images to the container registry. The server then runs `make deploy TAG=v1.4.0`. |
| `dependabot.yml` | Pull requests for out-of-date dependencies: weekly for Python and npm packages, monthly for base images and GitHub Actions. |
| `pull_request_template.md` | The checklist every pull request starts with; `/self-review` reads it too. |
| `ISSUE_TEMPLATE/` | Forms for a new piece of work (`ISSUE_TEMPLATE/story.yml`) and for a support request (`ISSUE_TEMPLATE/support.yml`); `ISSUE_TEMPLATE/config.yml` is the chooser's setting (blank issues stay allowed). |
