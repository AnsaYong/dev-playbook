# `nginx/`

The web server in front of the application, built into the `nginx` image.

| File | Role |
|---|---|
| `default.conf` | The rate-limit zones, the backend upstream and the server blocks. With TLS: port 80 answers the certificate challenge and the health check and redirects the rest to HTTPS, and port 443 holds the certificate settings. |
| `snippets/app.conf` | The part shared by both server blocks: upload size limit, security headers (including the content security policy), `/metrics` closed to the outside, the rate-limited login, and the proxied backend, static and frontend locations. Change a header here once. |

Check a change with `docker compose exec nginx nginx -t` before restarting. A site served by Nginx
on the host instead of this container is described in [`runbook/08-variations.md`](../runbook/08-variations.md).
