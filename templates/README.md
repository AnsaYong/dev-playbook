# Templates

Ready-made starting points that turn the playbook's written defaults into working files.
The stages say what to do; a template does it for you, so a new project starts already
following the playbook instead of being retrofitted later.

## What is here

| Folder | What it generates | Use it when |
|---|---|---|
| [`project/`](project/) | A complete, runnable web project (Django or FastAPI backend, React, Postgres, Compose, with CI, deploy, backup and monitoring) | Starting any new project |

Templates are rendered with [Copier](https://copier.readthedocs.io), which asks a few
questions and writes a new project folder. Nothing here is meant to be run or edited
inside the playbook repo itself.

## How it fits with the rest of the playbook

- **Stage defaults change, the template changes with them.** If a playbook change does not
  touch a template, a checklist or an ADR, it probably does not need writing down (see the
  root `README.md`).
- **Existing projects can catch up.** Run `copier update` in a project to pull in newer
  template changes.
- **Walkthrough:** the root `README.md` shows when in a project's life to use the template
  and what to do next.
