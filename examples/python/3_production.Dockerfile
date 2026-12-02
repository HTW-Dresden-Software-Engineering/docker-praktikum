# Step 3: production-ready image.
# Builds on 2_multi_stage.Dockerfile and adds:
#   - a non-root user
#   - a dedicated data directory for the SQLite database (mount a volume here!)
#   - a HEALTHCHECK
#   - Python settings that suit containers

FROM python:3.15-slim@sha256:08a4c22c92b79ec821a7ad49768480039ee5b7accac3955228e75366e30abc8e AS base
# Don't write .pyc files into the image, and print logs immediately
# (otherwise "docker logs" may show output late because it is buffered).
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY main.py .

FROM base AS test
COPY requirements-dev.txt .
RUN pip install --no-cache-dir -r requirements-dev.txt
COPY unit_tests.py .
RUN python -m pytest -q unit_tests.py

FROM base AS runtime

# By default containers run as root. If an attacker breaks out of the app, they
# are root inside the container. Create an unprivileged user and switch to it.
RUN useradd --uid 10001 --no-create-home --shell /usr/sbin/nologin appuser \
    && mkdir -p /app/data \
    && chown appuser:appuser /app/data

# The database lives in /app/data. Mount a volume there to keep the data when
# the container is removed:  docker run -v backend-data:/app/data ...
# (A new, empty named volume copies this directory's owner, so appuser can write to it.)
ENV DB_PATH=/app/data/users.db

USER appuser

EXPOSE 8000

# Docker runs this command regularly; the container is marked "healthy" or
# "unhealthy" (see "docker ps"). The slim image has no curl, so use Python itself.
HEALTHCHECK --interval=10s --timeout=3s --start-period=5s --retries=3 \
    CMD ["python", "-c", "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/health', timeout=2)"]

CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]
