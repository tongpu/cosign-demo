# Stage 0: Build dependencies in builder
FROM registry.access.redhat.com/hi/python:3.15.3-builder@sha256:7c316a7297af336f52b62cad15bf63a0f36839a7a4177e2c0e5c9a9c49650206 AS builder
USER 0
WORKDIR /app
COPY pylock.toml .
RUN python3 -m venv /opt/venv && /opt/venv/bin/pip install -r pylock.toml

# Stage 1: Construct deployment image
FROM registry.access.redhat.com/hi/python:3.15.3-runtime@sha256:fc2acf0699c61674c25aef38a8cd2ce6887f55b37beb91e6c84187da1fb156ad

WORKDIR /app

COPY --from=builder /opt/venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"

COPY app.py wsgi.py .
EXPOSE 8080
STOPSIGNAL SIGINT

ENTRYPOINT ["gunicorn", "--bind", "0.0.0.0:8080", "wsgi:app"]
