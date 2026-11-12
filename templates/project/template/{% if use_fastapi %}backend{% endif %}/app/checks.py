"""Production configuration checks: the FastAPI counterpart of ``manage.py check --deploy``.

Run as ``python -m app.checks``. Exits non-zero and lists every problem found. CI runs it,
and run it on the server before go-live (stage 08).
"""

import sys

from app.config import settings


def run() -> list[str]:
    problems = []
    if settings.debug:
        problems.append("APP_DEBUG must be false")
    hosts = settings.allowed_hosts_list
    if not hosts or "*" in hosts:
        problems.append("APP_ALLOWED_HOSTS must list explicit hostnames, not '*' or empty")
    if settings.postgres_password == "":  # noqa: S105
        problems.append("POSTGRES_PASSWORD is empty")
    return problems


def main() -> int:
    problems = run()
    for problem in problems:
        print(f"CHECK FAILED: {problem}", file=sys.stderr)  # noqa: T201
    if not problems:
        print("Production config checks passed")  # noqa: T201
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
