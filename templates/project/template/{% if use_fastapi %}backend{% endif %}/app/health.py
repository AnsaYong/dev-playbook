"""Health endpoints (stage 09). Used by the Docker healthcheck, uptime checks and deploys."""

from pathlib import Path

from alembic.config import Config
from alembic.runtime.migration import MigrationContext
from alembic.script import ScriptDirectory
from fastapi import APIRouter
from fastapi.responses import JSONResponse
from sqlalchemy import text

from app.db import engine

router = APIRouter(include_in_schema=False)

_ALEMBIC_INI = Path(__file__).resolve().parent.parent / "alembic.ini"


@router.get("/health/live")
def live() -> dict[str, str]:
    """Process is up. No dependencies; used by the Docker healthcheck."""
    return {"status": "ok"}


def _db_ping() -> None:
    with engine.connect() as connection:
        connection.execute(text("SELECT 1"))


def _migration_state() -> str:
    """'ok' when the database is at the newest revision, else how it differs."""
    config = Config(str(_ALEMBIC_INI))
    config.set_main_option("script_location", str(_ALEMBIC_INI.parent / "migrations"))
    heads = set(ScriptDirectory.from_config(config).get_heads())
    with engine.connect() as connection:
        current = set(MigrationContext.configure(connection).get_current_heads())
    return "ok" if current == heads else "pending"


@router.get("/health/ready")
def ready() -> JSONResponse:
    """DB reachable and all migrations applied; used by uptime checks and deploys."""
    checks: dict[str, str] = {}
    try:
        _db_ping()
        checks["database"] = "ok"
        checks["migrations"] = _migration_state()
    except Exception as exc:  # noqa: BLE001 - report any failure as not ready
        checks["database"] = f"error: {exc.__class__.__name__}"

    healthy = all(value == "ok" for value in checks.values()) and len(checks) == 2
    return JSONResponse(
        {"status": "ok" if healthy else "unavailable", "checks": checks},
        status_code=200 if healthy else 503,
    )
