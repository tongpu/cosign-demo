# Stage 0: Build dependencies in builder
FROM registry.access.redhat.com/hi/python:3.15.3-builder@sha256:4f17b13fdd53232ebb40caae62cb51c9170793a1c5ebb556ab7325fa717f2bf9 AS builder
USER 0
WORKDIR /app
COPY pylock.toml .
RUN python3 -m venv /opt/venv && /opt/venv/bin/pip install -r pylock.toml

# Stage 1: Construct deployment image
FROM registry.access.redhat.com/hi/python:3.15.3-runtime@sha256:ddef30c338dbb11eb86331f043e591ebe13ba3d86f1171ef64608f124dfe3098

WORKDIR /app

COPY --from=builder /opt/venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"

COPY app.py wsgi.py .
EXPOSE 8080
STOPSIGNAL SIGINT

ENTRYPOINT ["gunicorn", "--bind", "0.0.0.0:8080", "wsgi:app"]
