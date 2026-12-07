"""Alembic environment. Reads the database URL and model metadata from the app itself."""

from alembic import context
from sqlalchemy import create_engine

from app import audit  # noqa: F401  (a module that defines models: autogenerate must see it)
from app.config import settings
from app.db import Base

# Import every other module that defines models here too, e.g.:
# from app.models import sample  # noqa: F401

target_metadata = Base.metadata


def run_migrations_offline() -> None:
    context.configure(
        url=settings.database_url.render_as_string(hide_password=False),
        target_metadata=target_metadata,
        literal_binds=True,
        dialect_opts={"paramstyle": "named"},
    )
    with context.begin_transaction():
        context.run_migrations()


def run_migrations_online() -> None:
    connectable = create_engine(settings.database_url)
    with connectable.connect() as connection:
        context.configure(connection=connection, target_metadata=target_metadata)
        with context.begin_transaction():
            context.run_migrations()


if context.is_offline_mode():
    run_migrations_offline()
else:
    run_migrations_online()
