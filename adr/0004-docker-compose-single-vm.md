# ADR-0004: Docker Compose on a single Ubuntu LTS VM as the default runtime

- **Date:** 2026-11-08
- **Status:** Accepted
- **Applies to:** all projects

## Context

Typical hosts are client- or employer-owned VMware VMs, often without cloud access. I am
the only operator. Load is modest (tens to low hundreds of users).

## Decision

Run all services with Docker Compose on one Ubuntu 24.04 LTS VM, with restart policies,
health checks, resource limits, pull-based tagged deploys, and automated backups and
restore tests. Resilience comes from fast, rehearsed recovery (RTO ≤ 4 h), not from
redundancy.

## Alternatives considered

| Option | Why not |
|---|---|
| Kubernetes (k3s etc.) | Real HA needs ≥ 3 nodes; large ops burden for one person |
| PaaS (Render, Fly, Railway) | Great for my own SaaS; usually not allowed for client on-prem data |
| Bare-metal installs (systemd) | Harder to reproduce and upgrade; drift between hosts |

## Consequences

- **Good:** simple, reproducible, identical on laptop and server.
- **Bad:** single point of failure; host maintenance means downtime (schedule it).
- **Revisit when:** contractual availability > 99.9 %, or one VM is saturated. For my own SaaS products, a managed Postgres + PaaS may be preferable — write an ADR then.
