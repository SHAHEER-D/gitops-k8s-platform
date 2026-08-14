# --- build stage ---
# Installing deps in a separate stage keeps the final image free of
# build tooling and pip's cache, which matters for both image size and
# the security scan CI runs later (fewer packages = smaller attack surface).
FROM python:3.12-slim AS builder

WORKDIR /app
COPY src/requirements.txt .
RUN pip install --no-cache-dir --prefix=/install -r requirements.txt

# --- final stage ---
FROM python:3.12-slim

# Build arg -> environment variable, so the running app knows which
# version of itself it is. CI passes this in as the git SHA or tag at
# build time (see .github/workflows/ci.yaml).
ARG APP_VERSION=dev
ENV APP_VERSION=${APP_VERSION}

# Run as a non-root user. This is one of the most commonly checked
# things by both container security scanners and Kubernetes
# PodSecurity policies — running as root inside a container is a
# real, well-known escalation risk if the container is ever compromised.
RUN useradd --create-home --uid 10001 appuser
WORKDIR /app

COPY --from=builder /install /usr/local
COPY src/ .

USER appuser
EXPOSE 8080

# gunicorn, not `flask run` — flask's built-in server is explicitly
# documented as not production-safe (no proper concurrency, error
# handling). gunicorn is the standard production WSGI server for Flask.
CMD ["gunicorn", "--bind", "0.0.0.0:8080", "--workers", "2", "app:app"]
