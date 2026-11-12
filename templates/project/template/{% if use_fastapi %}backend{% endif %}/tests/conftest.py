"""Test setup: a throwaway database, migrated once per run, so dev/CI data is never touched."""

import os

import psycopg
import pytest

# Must happen before the app is imported: settings are read at import time.
_BASE_DB = os.environ.get("POSTGRES_DB", "app")
_TEST_DB = f"{_BASE_DB}_test"
os.environ["POSTGRES_DB"] = _TEST_DB


def _admin_connection() -> psycopg.Connection:
    return psycopg.connect(
        dbname="postgres",
        user=os.environ.get("POSTGRES_USER", "app"),
        password=os.environ.get("POSTGRES_PASSWORD", ""),
        host=os.environ.get("POSTGRES_HOST", "localhost"),
        port=os.environ.get("POSTGRES_PORT", "5432"),
        autocommit=True,
    )


@pytest.fixture(scope="session", autouse=True)
def database():
    from alembic import command
    from alembic.config import Config

    with _admin_connection() as admin:
        admin.execute(f'DROP DATABASE IF EXISTS "{_TEST_DB}" WITH (FORCE)')
        admin.execute(f'CREATE DATABASE "{_TEST_DB}"')
    command.upgrade(Config("alembic.ini"), "head")
    yield
    from app.db import engine

    engine.dispose()
    with _admin_connection() as admin:
        admin.execute(f'DROP DATABASE IF EXISTS "{_TEST_DB}" WITH (FORCE)')


@pytest.fixture
def client():
    from fastapi.testclient import TestClient

    from app.main import app

    with TestClient(app, base_url="http://localhost") as test_client:
        yield test_client
