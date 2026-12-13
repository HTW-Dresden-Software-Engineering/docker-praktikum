# Template: Flask
# A starting point, not a finished solution. Adapt every line marked with TODO.
#
#   docker build -t myapp-backend:1.0 .
#   docker run --rm -p 8000:8000 myapp-backend:1.0

FROM python:3.15-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /app

# Dependencies first. requirements.txt must contain gunicorn:
# "flask run" is a development server and not meant for production.
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# TODO: copy your application code
COPY . .

RUN useradd --uid 10001 --no-create-home --shell /usr/sbin/nologin appuser
USER appuser

# TODO: OCI labels - GHCR links the package to your repository and shows
# description and license on the package page (see tasks 4 and 6).
# LABEL org.opencontainers.image.title="myapp-backend" \
#       org.opencontainers.image.source="https://github.com/<github-user>/<repository>" \
#       org.opencontainers.image.description="Backend of my project" \
#       org.opencontainers.image.licenses="MIT"

EXPOSE 8000

# TODO: add a lightweight endpoint such as GET /health to your app
HEALTHCHECK --interval=10s --timeout=3s --start-period=10s --retries=3 \
    CMD ["python", "-c", "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/health', timeout=2)"]

# TODO: "app:app" means: module app.py, Flask object named "app".
# With an application factory use "app:create_app()".
CMD ["gunicorn", "--bind", "0.0.0.0:8000", "--workers", "2", "app:app"]
