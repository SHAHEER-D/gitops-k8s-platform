import os
import socket
import time
from datetime import datetime, timezone

from flask import Flask, jsonify, request
from prometheus_client import Counter, Histogram, generate_latest, CONTENT_TYPE_LATEST

app = Flask(__name__)

# Standard RED-method metrics (Rate, Errors, Duration) — the same three
# numbers most real HTTP services expose, which is what makes them easy
# for the kube-prometheus-stack/Grafana defaults to plug into without
# any custom dashboard work.
REQUEST_COUNT = Counter(
    "http_requests_total", "Total HTTP requests", ["method", "path", "status"]
)
REQUEST_LATENCY = Histogram(
    "http_request_duration_seconds", "HTTP request latency", ["method", "path"]
)


@app.before_request
def _start_timer():
    request._start_time = time.time()


@app.after_request
def _record_metrics(response):
    # Excludes /metrics itself from its own metrics — otherwise Prometheus
    # scraping this endpoint every 30s would show up as permanent traffic.
    if request.path != "/metrics":
        REQUEST_LATENCY.labels(request.method, request.path).observe(
            time.time() - request._start_time
        )
        REQUEST_COUNT.labels(request.method, request.path, response.status_code).inc()
    return response

# APP_VERSION is baked in at build time (see the Dockerfile) so that when
# CI builds a new image and ArgoCD rolls it out, you can literally see the
# version number change by hitting this endpoint — a simple, honest way to
# prove the whole pipeline (git push -> image -> deploy) actually worked,
# rather than just trusting that it did.
APP_VERSION = os.environ.get("APP_VERSION", "dev")


@app.get("/healthz")
def healthz():
    """Liveness/readiness target. Kubernetes hits this constantly —
    keep it fast and dependency-free so a slow downstream service never
    makes Kubernetes think a healthy pod is dead."""
    return jsonify(status="ok"), 200


@app.get("/metrics")
def metrics():
    """Prometheus scrapes this — see charts/sample-app/templates/servicemonitor.yaml
    for what tells Prometheus this endpoint exists at all."""
    return generate_latest(), 200, {"Content-Type": CONTENT_TYPE_LATEST}


@app.get("/")
def index():
    return jsonify(
        message="Hello from the GitOps platform sample app",
        version=APP_VERSION,
        hostname=socket.gethostname(),  # == pod name in Kubernetes
        served_at=datetime.now(timezone.utc).isoformat(),
    )


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8080)
