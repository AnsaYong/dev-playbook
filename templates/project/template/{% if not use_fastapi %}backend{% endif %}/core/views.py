"""Health endpoints (stage 09) and a sample authenticated endpoint."""

from django.db import connection
from django.db.migrations.executor import MigrationExecutor
from django.http import JsonResponse
from rest_framework.decorators import api_view
from rest_framework.response import Response


def live(request):
    """Process is up. No dependencies — used by the Docker healthcheck."""
    return JsonResponse({"status": "ok"})


def _db_ping() -> None:
    with connection.cursor() as cursor:
        cursor.execute("SELECT 1")


def ready(request):
    """DB reachable and all migrations applied — used by uptime checks and deploys."""
    checks = {}
    try:
        _db_ping()
        checks["database"] = "ok"
        executor = MigrationExecutor(connection)
        pending = executor.migration_plan(executor.loader.graph.leaf_nodes())
        checks["migrations"] = "ok" if not pending else f"{len(pending)} pending"
    except Exception as exc:  # noqa: BLE001 — report any failure as not ready
        checks["database"] = f"error: {exc.__class__.__name__}"

    healthy = all(value == "ok" for value in checks.values()) and len(checks) == 2
    return JsonResponse(
        {"status": "ok" if healthy else "unavailable", "checks": checks},
        status=200 if healthy else 503,
    )


@api_view(["GET"])
def me(request):
    user = request.user
    return Response({"username": user.get_username(), "is_staff": user.is_staff})
