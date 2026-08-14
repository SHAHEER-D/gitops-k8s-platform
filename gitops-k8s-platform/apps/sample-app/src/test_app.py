"""Minimal test suite. CI runs this before it ever builds a container
image — the whole point of a CI/CD pipeline is that a broken app never
even gets far enough to be packaged and deployed."""

from app import app


def client():
    return app.test_client()


def test_healthz_returns_ok():
    resp = client().get("/healthz")
    assert resp.status_code == 200
    assert resp.get_json()["status"] == "ok"


def test_index_returns_version():
    resp = client().get("/")
    assert resp.status_code == 200
    body = resp.get_json()
    assert "version" in body
    assert "hostname" in body


def test_metrics_exposes_prometheus_format():
    resp = client().get("/metrics")
    assert resp.status_code == 200
    assert b"http_requests_total" in resp.data
