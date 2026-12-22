# Stage 0: Build dependencies in builder
FROM registry.access.redhat.com/hi/python:3.15.3-builder@sha256:6efae9ea7df25e07dfc200de8d03b67fa3dbb8a0d22272bb7ada30441cfd3ad4 AS builder
USER 0
WORKDIR /app
COPY pylock.toml .
RUN python3 -m venv /opt/venv && /opt/venv/bin/pip install -r pylock.toml

# Stage 1: Construct deployment image
FROM registry.access.redhat.com/hi/python:3.15.3@sha256:d9f0b93870fd5db3be352b003e835c01b40c284ffacd7fa1e317d76605d2ce57

WORKDIR /app

COPY --from=builder /opt/venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"

COPY app.py wsgi.py .
EXPOSE 8080
STOPSIGNAL SIGINT

ENTRYPOINT ["gunicorn", "--bind", "0.0.0.0:8080", "wsgi:app"]
