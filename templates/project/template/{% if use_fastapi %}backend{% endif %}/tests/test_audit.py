import pytest
from sqlalchemy.exc import DBAPIError

from app import audit
from app.db import SessionLocal


@pytest.fixture
def session():
    with SessionLocal() as session:
        yield session


def test_record_stores_actor_target_and_detail(session):
    event = audit.record(session, "export.samples", actor="alice", target="samples", rows=12)
    stored = session.get(audit.AuditEvent, event.id)
    assert (stored.actor, stored.target, stored.detail) == ("alice", "samples", {"rows": 12})
    assert stored.created_at is not None


def test_events_cannot_be_changed_or_deleted(session):
    event = audit.record(session, "probe")
    event_id = event.id
    event.action = "edited"
    with pytest.raises(DBAPIError):
        session.commit()
    session.rollback()
    with pytest.raises(DBAPIError):
        session.delete(session.get(audit.AuditEvent, event_id))
        session.commit()
    session.rollback()
    assert session.get(audit.AuditEvent, event_id).action == "probe"
