"""Baseline: empty first revision.

It exists so the database always records a revision (``alembic_version``), which the health
check and the restore test rely on. Later revisions chain from here.

Revision ID: 0001
Revises:
"""

revision = "0001"
down_revision = None
branch_labels = None
depends_on = None


def upgrade() -> None:
    pass


def downgrade() -> None:
    pass
