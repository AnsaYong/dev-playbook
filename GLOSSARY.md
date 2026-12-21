# Glossary

Every abbreviation and acronym used in this playbook, its template and registers,
grouped by topic. "Where" points to the main place it is used.

When you add a new abbreviation anywhere in the playbook, add it here in the same commit,
and spell it out at its first use in the file, e.g. "Recovery Time Objective (RTO)".
CI fails if a Markdown file uses a capitalised abbreviation that is missing here
(`scripts/check-glossary.py`).

## Planning, process & documentation

| Term | Stands for | Meaning here | Where |
|---|---|---|---|
| ADR | Architecture Decision Record | Short dated note recording one decision, its alternatives and consequences. Never edited after acceptance, only superseded | `adr/`, all stages |
| NFR | Non-Functional Requirement | *How well* and *under what constraints* a system must work (hosting, security, availability, volume), as opposed to *what* it does | 01, 02 |
| SLA | Service Level Agreement | Contracted promise to a client: uptime, response times to incidents | 11, readiness |
| FILL | (marker, not an abbreviation) | Placed in generated files where only you can write the text. `make check-agent ARGS=--final` fails while one is left | 13 |
| DONE | Completion status | The agent's last line when the work is complete, verified and documented. The others: DONE_WITH_CONCERNS, BLOCKED, NEEDS_CONTEXT | 13 |
| BLOCKED | Completion status | The agent cannot proceed, and says what blocks it and what it tried | 13 |
| SBOM | Software Bill of Materials | A machine-readable list of every package inside an image, so "are we running the affected version?" is a search, not a hunt. Written as CycloneDX by `make sbom` | 06, 08 |
| SLO | Service Level Objective | Internal reliability target you measure (for example 99.5 % availability a month). Equal to or tighter than the SLA. The failure it allows is the *error budget* | 00, 09 |
| LOI | Letter of Intent | Written, non-binding commitment from a prospective client; evidence of demand | 01 |
| PR | Pull Request | Proposed merge of a branch on GitHub, where CI runs and changes are reviewed | 04, 06 |
| E2E | End-to-End (test) | Test that drives the real UI through a full user journey (login → upload → report) | 05 |
| POPIA | Protection of Personal Information Act (South Africa) | Law governing personal data: classification, retention, security, breach notification | 01, 08 |
| TAT | Turnaround Time | Elapsed time for a sample/job from receipt to reported result | 01 (example) |
| SemVer | Semantic Versioning | `vMAJOR.MINOR.PATCH`: major = breaking change, minor = new feature, patch = fix | 04, 06 |
| LTS | Long-Term Support | Release maintained with security fixes for years (Ubuntu 24.04 LTS, Django LTS) | 07, 12 |
| IT | Information Technology | The client's internal IT department | 10, runbook |
| ML | Machine Learning | Model-training or heavy numeric workloads, run as a separate worker service rather than inside the web app | 02 |
| UX | User Experience | How easy and clear the product is to use; wireframes come before build | roadmap |
| WCAG | Web Content Accessibility Guidelines | Accessibility standard; levels A, AA and AAA | roadmap |
| AA | (WCAG conformance level) | The middle level, and the usual legal and contractual target | roadmap |
| PII | Personally Identifiable Information | Data that identifies a person; keep it out of analytics events | tool inventory |
| DPA | Data Processing Agreement | Contract with a vendor that processes personal data for you | ADR-0007 |

## Resilience & operations

| Term | Stands for | Meaning here | Where |
|---|---|---|---|
| RPO | Recovery Point Objective | Maximum acceptable data loss, measured in time. Daily backups → RPO ≤ 24 h | 00, 10 |
| RTO | Recovery Time Objective | Maximum acceptable time to restore service after a failure. Default ≤ 4 h | 00, 10, runbook |
| DR | Disaster Recovery | Rebuilding the service after losing the host, data centre or data | 10 |
| HA | High Availability | Redundant setup that keeps running when one node fails. Deliberately *not* the default (ADR-0004) | ADR-0004 |
| 3-2-1 | (backup rule) | 3 copies of data, on 2 different media, 1 of them off-site | 10 |
| 12-factor | The Twelve-Factor App | Methodology for web apps; here mainly: config comes from environment variables | 03 |
| p95 | 95th percentile | 95 % of requests are faster than this value; better than average for latency | 09 |
| 5xx | HTTP 500–599 status codes | Server-side errors; used in the error-rate alert | 09, alerts |

## Software & architecture

| Term | Stands for | Meaning here | Where |
|---|---|---|---|
| API | Application Programming Interface | Here: the backend's HTTP/JSON interface under `/api/v1/` | 02, 04 |
| REST | Representational State Transfer | Style of HTTP API built around resources and standard verbs (GET, POST…) | 02 |
| DRF | Django REST Framework | Django library used to build the API | 02, ADR-0001 |
| ORM | Object-Relational Mapper | Layer that maps Python classes to database tables (Django ORM, or SQLAlchemy in FastAPI projects) | 02, ADR-0002 |
| ASGI | Asynchronous Server Gateway Interface | Standard for async Python web servers; FastAPI runs on it, served by uvicorn | 02, 07, ADR-0006 |
| SPA | Single-Page Application | Frontend (React) loaded once in the browser, talking to the API | 02, ADR-0001 |
| UI | User Interface | — | ADR-0001 |
| CRUD | Create, Read, Update, Delete | Basic data-entry operations | ADR-0001 |
| HTMX | (library name, from "HTML extensions") | Library for interactive pages with server-rendered HTML; considered alternative to React | ADR-0001 |
| JS | JavaScript | — | 04 |
| JSON | JavaScript Object Notation | Text data format used by the API and logs | 09, settings |
| DB | Database | — | everywhere |
| DDL | Data Definition Language | SQL that changes structure (`CREATE TABLE`, `ALTER`); run by the migrator role | 08 |
| SQL | Structured Query Language | The language used to query and change PostgreSQL | ADR-0007, `db/roles.sh` |
| ERD | Entity-Relationship Diagram | Diagram of tables and their relationships | 02 |
| RLS | Row-Level Security | PostgreSQL feature that filters rows per session; enforces tenant isolation | 02, 05, 08, ADR-0002 |
| BYPASSRLS | (PostgreSQL role attribute) | Lets a role ignore RLS. The app role must **not** have it | `tenancy.py`, `db/roles.sh` |
| DSN | Data Source Name | Connection string, e.g. for Sentry or Postgres | 09, compose |
| CSV | Comma-Separated Values | Plain tabular export format | template README |
| ID | Identifier | — | — |

## Security & identity

| Term | Stands for | Meaning here | Where |
|---|---|---|---|
| TLS | Transport Layer Security | Encryption behind HTTPS; certificates terminate at Nginx | 07, 08 |
| HTTP / HTTPS | Hypertext Transfer Protocol (Secure) | HTTPS = HTTP over TLS | 07, 08 |
| HSTS | HTTP Strict Transport Security | Header telling browsers to use HTTPS only for this site | 08, nginx |
| CSP | Content Security Policy | Header restricting where scripts/styles may load from; mitigates cross-site scripting (XSS) | 08, nginx |
| CSRF | Cross-Site Request Forgery | Attack that tricks a logged-in browser into sending requests; Django blocks it | 08 |
| CA | Certificate Authority | Issues TLS certificates (Let's Encrypt, or the client's internal CA) | 07 |
| MFA | Multi-Factor Authentication | Login needing a second factor (authenticator app); mandatory for admins | 08, ADR-0003 |
| SSO | Single Sign-On | Users log in once with their company identity and access many apps | 01, ADR-0003 |
| OIDC | OpenID Connect | Login standard on top of OAuth 2.0; Keycloak speaks it | 02, ADR-0003 |
| IdP | Identity Provider | The system that authenticates users (Keycloak, Entra ID, Google) | ADR-0003 |
| JWT | JSON Web Token | Signed token carrying user claims; the API validates it | ADR-0003, `oidc.py`, `security.py` |
| JWKS | JSON Web Key Set | Public keys published by Keycloak to verify JWT signatures | `oidc.py`, `security.py` |
| RS256 | RSA signature with SHA-256 | The JWT signing algorithm accepted | `oidc.py`, `security.py` |
| PKCE | Proof Key for Code Exchange | OAuth extension that makes browser/SPA logins safe without a client secret | ADR-0001, ADR-0003 |
| STRIDE | Spoofing, Tampering, Repudiation, Information disclosure, Denial of service, Elevation of privilege | Checklist of threat types used in threat modelling | roadmap |
| SSH | Secure Shell | Encrypted remote login, also usable for git | 07, runbook |
| CVE | Common Vulnerabilities and Exposures | Public ID for a known security flaw (e.g. CVE-2024-1234) | 06, 08 |
| AI | Artificial intelligence | Here: an assistant that reviews a diff and suggests changes. Advice, never a gate | 04 |
| MPL | Mozilla Public License | Open-source licence; MPL-2.0 requires sharing changes to the licensed files only, so using the tool is unrestricted | tool inventory |
| CVSS | Common Vulnerability Scoring System | 0 to 10 severity score attached to a CVE; sets the patch deadline (stage 11) | 11 |
| OWASP | Open Worldwide Application Security Project | Security community; publishes ZAP and the Top 10 web risks | 08 |
| ZAP | Zed Attack Proxy | OWASP's free web-app security scanner; baseline scan before go-live | 08 |
| SHA | Secure Hash Algorithm | Here usually the **git commit SHA**: the commit's unique hash, used to tag images | 04, 06 |
| IAM | Identity and Access Management | Who can do what on a cloud account | ADR-0007 |
| SPF | Sender Policy Framework | DNS record listing the servers allowed to send your domain’s mail | ADR-0007, tool inventory |
| DKIM | DomainKeys Identified Mail | Signature proving a message really came from your domain | ADR-0007, tool inventory |
| DMARC | Domain-based Message Authentication, Reporting and Conformance | DNS policy telling receivers what to do when SPF or DKIM fail | ADR-0007, tool inventory |

## Infrastructure & hosting

| Term | Stands for | Meaning here | Where |
|---|---|---|---|
| VM | Virtual Machine | The Ubuntu server everything runs on (often client-owned, on VMware) | 02, 07, ADR-0004 |
| VPS | Virtual Private Server | Small rented cloud VM, e.g. for the external uptime checker | ADR-0005 |
| vCPU | Virtual CPU | CPU cores allocated to a VM | 07 |
| RAM | Random-Access Memory | — | 07 |
| CPU | Central Processing Unit | The processor; `nproc` counts its cores on a Linux host | runbook |
| MB | Megabyte | — | runbook |
| FHS | Filesystem Hierarchy Standard | The Linux convention for where files belong (`/opt`, `/var/log`, `/var/backups`, `/etc`) | 07, ADR-0010, runbook |
| VPN | Virtual Private Network | Encrypted link into a client's network; the usual way to reach an internal server | runbook |
| PEM | Privacy-Enhanced Mail (file format) | Text format for certificates and keys; what Nginx reads | runbook |
| PKCS | Public-Key Cryptography Standards | `PKCS#12` (`.pfx`) is a password-protected bundle of a certificate and its key; extract it to PEM first | runbook |
| STARTTLS | (upgrade an open connection to TLS) | How mail on port 587 becomes encrypted, as opposed to port 465 which is encrypted from the start | runbook |
| GB | Gigabyte | — | 07 |
| OS | Operating System | — | 07, 11 |
| IP | Internet Protocol (address) | Network address of the host | 07, 10 |
| URL | Uniform Resource Locator | A web address, e.g. `https://app.example.co.za/health/ready` | 07, runbook |
| DNS | Domain Name System | Maps hostnames to IP addresses; updated after a DR move | 10 |
| CDN | Content Delivery Network | Servers near users that cache and deliver content | ADR-0007, tool inventory |
| AWS | Amazon Web Services | Cloud provider; only its public design articles are linked | resources |
| CAP | Consistency, Availability, Partition tolerance | Theorem on what a distributed store can guarantee during a network split | resources |
| IBM | International Business Machines | Publisher of some linked explainer articles | resources |
| MDN | Mozilla Developer Network | Web platform documentation, linked from the reading list | resources |
| TCP | Transmission Control Protocol | Network connection, as opposed to a local socket inside a container | `restore-test.sh` |
| SMTP | Simple Mail Transfer Protocol | Standard protocol for sending email | ADR-0007, tool inventory |
| NAS | Network-Attached Storage | File server on the client network; possible backup target | 10 |
| S3 | Simple Storage Service (Amazon) | Object storage; "S3-compatible" = any storage speaking that API | 10 |
| B2 | Backblaze B2 | Low-cost S3-compatible storage for off-site backups | 10 |
| SaaS | Software as a Service | Hosted software paid by subscription (Sentry, UptimeRobot) | 02, 09 |
| PaaS | Platform as a Service | Hosted app platform (Render, Fly, Railway) | ADR-0004 |
| k8s | Kubernetes ("k" + 8 letters + "s") | Container orchestrator for multi-node clusters; not the default | 07, ADR-0004 |
| k3s | (lightweight Kubernetes) | Small Kubernetes distribution | ADR-0004 |
| WSL | Windows Subsystem for Linux | Run Linux tools on Windows | `build-docs.sh` |

## Build, CI/CD & tooling

| Term | Stands for | Meaning here | Where |
|---|---|---|---|
| CI | Continuous Integration | Every push is automatically linted, tested and scanned (GitHub Actions) | 04, 06 |
| CD | Continuous Delivery / Deployment | Automated path from a merged commit to a release; here, tag → images → `make deploy` | 06 |
| GHCR | GitHub Container Registry | Where Docker images are pushed (`ghcr.io/...`) | 06, release workflow |
| ELK | Elasticsearch, Logstash, Kibana | Heavy log-search stack; rejected in favour of Loki-if-needed | ADR-0005 |
| PDF | Portable Document Format | — | `build-docs.sh` |
| UTF-8 | Unicode Transformation Format, 8-bit | Standard text encoding | `.editorconfig` |
| VS Code | Visual Studio Code | The default editor | 03 |
| DC / DCDEV | (Makefile variables) | Shorthand for `docker compose -f compose.yml` and the same plus `compose.dev.yml` | template Makefile |
| LR / TB | Left-to-Right / Top-to-Bottom | Mermaid diagram directions | `ARCHITECTURE.md` |
| YYYY-MM-DD, HH:MM | (date/time formats) | ISO 8601 date and 24-hour time placeholders | ADR template, incident log |

## Software licences (tool inventory)

| Term | Stands for | Practical meaning |
|---|---|---|
| MIT | Massachusetts Institute of Technology licence | Permissive: use freely, keep the notice |
| BSD | Berkeley Software Distribution licence | Permissive, like MIT |
| Apache-2.0 | Apache License 2.0 | Permissive, with an explicit patent grant |
| PSF | Python Software Foundation licence | Permissive (Python itself) |
| GPL | GNU General Public License | Copyleft: if you *distribute* modified versions, you must share the source |
| LGPL | GNU Lesser GPL | Weaker copyleft: using the library unmodified from your own code is fine; changes to the library itself must be shared. Example: psycopg |
| AGPL | GNU Affero GPL | Like GPL, but also triggered by offering modified software **over a network**. Fine to *run* Grafana unmodified; take care before modifying and hosting it for clients |

## Domain terms (mineralogy examples)

| Term | Stands for | Meaning |
|---|---|---|
| TIMA | TESCAN Integrated Mineral Analyzer | Automated mineralogy SEM system; its exports are an example parser input |
| MLA | Mineral Liberation Analyser | Automated mineralogy system (FEI/Thermo Fisher) |
