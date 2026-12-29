"""Unit tests for the task API."""

import pytest
from fastapi.testclient import TestClient

from app.main import app, tasks

client = TestClient(app)


@pytest.fixture(autouse=True)
def clear_tasks():
    """Start every test with no tasks."""
    tasks.clear()


def test_home():
    """The home page responds with a message."""
    response = client.get("/")
    assert response.status_code == 200
    assert "message" in response.json()


def test_health():
    """The health check reports ok."""
    response = client.get("/health")
    assert response.status_code == 200
    assert response.json() == {"status": "ok"}


def test_create_and_list_task():
    """A created task appears in the list."""
    response = client.post("/tasks", json={"title": "Learn CI"})
    assert response.status_code == 201
    assert response.json() == {"id": 1, "title": "Learn CI"}
    assert client.get("/tasks").json() == {"1": "Learn CI"}


def test_empty_title_is_rejected():
    """A task must have a title."""
    assert client.post("/tasks", json={"title": ""}).status_code == 422


def test_delete_task():
    """A deleted task is removed from the list."""
    client.post("/tasks", json={"title": "Temporary"})
    assert client.delete("/tasks/1").status_code == 204
    assert client.get("/tasks").json() == {}


def test_delete_missing_task():
    """Deleting an unknown task returns 404."""
    assert client.delete("/tasks/99").status_code == 404
