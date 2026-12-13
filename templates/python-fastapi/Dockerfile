# Template: FastAPI
# A starting point, not a finished solution. Adapt every line marked with TODO.
#
#   docker build -t myapp-backend:1.0 .
#   docker run --rm -p 8000:8000 myapp-backend:1.0

FROM python:3.15-slim

# Don't write .pyc files, and print logs immediately (no buffering)
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /app

# Dependencies first: this layer stays cached until requirements.txt changes.
# requirements.txt should pin exact versions (e.g. generated with pip-compile or uv).
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# TODO: copy your application code (a package folder or single modules)
COPY app/ ./app/

# Run as an unprivileged user instead of root
RUN useradd --uid 10001 --no-create-home --shell /usr/sbin/nologin appuser
USER appuser

# TODO: OCI labels - GHCR links the package to your repository and shows
# description and license on the package page (see tasks 4 and 6).
# LABEL org.opencontainers.image.title="myapp-backend" \
#       org.opencontainers.image.source="https://github.com/<github-user>/<repository>" \
#       org.opencontainers.image.description="Backend of my project" \
#       org.opencontainers.image.licenses="MIT"

EXPOSE 8000

# TODO: add a lightweight endpoint such as GET /health to your app.
# The slim image has no curl, so Python itself performs the request.
HEALTHCHECK --interval=10s --timeout=3s --start-period=10s --retries=3 \
    CMD ["python", "-c", "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/health', timeout=2)"]

# TODO: "app.main:app" means: module app/main.py, FastAPI object named "app"
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
