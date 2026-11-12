# ADR-0001: Record architecture decisions; inherit playbook defaults

- **Date:** (project start)
- **Status:** Accepted

## Context

This project was scaffolded from the engineering playbook, which already decides the
default stack (Django/DRF or FastAPI, React/Vite, PostgreSQL with RLS, optional Keycloak, Docker
Compose on one VM, Prometheus/Grafana).

## Decision

Project-specific decisions, and every deviation from playbook defaults, are recorded as
ADRs in this folder using the playbook's ADR template.

## Consequences

Anyone taking over can see why the system differs from the standard setup.
