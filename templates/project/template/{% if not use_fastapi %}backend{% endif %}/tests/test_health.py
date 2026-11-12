from unittest import mock

import pytest
from django.db.utils import OperationalError


@pytest.mark.django_db
def test_live_returns_ok(client):
    response = client.get("/health/live")
    assert response.status_code == 200
    assert response.json()["status"] == "ok"


@pytest.mark.django_db
def test_ready_ok_when_db_up_and_migrated(client):
    response = client.get("/health/ready")
    assert response.status_code == 200
    assert response.json()["checks"] == {"database": "ok", "migrations": "ok"}


@pytest.mark.django_db
def test_ready_503_when_db_down(client):
    with mock.patch("core.views._db_ping", side_effect=OperationalError):
        response = client.get("/health/ready")
    assert response.status_code == 503
    assert response.json()["status"] == "unavailable"


@pytest.mark.django_db
def test_api_requires_authentication(client):
    response = client.get("/api/v1/me/")
    assert response.status_code in (401, 403)


@pytest.mark.django_db
def test_api_returns_current_user(client, django_user_model):
    user = django_user_model.objects.create_user("alice", password="a-long-test-password")
    client.force_login(user)
    response = client.get("/api/v1/me/")
    assert response.status_code == 200
    assert response.json()["username"] == "alice"
