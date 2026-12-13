# Template: Django
# A starting point, not a finished solution. Adapt every line marked with TODO.
#
#   docker build -t myapp-backend:1.0 .
#   docker run --rm -p 8000:8000 -e DJANGO_SECRET_KEY=... myapp-backend:1.0

FROM python:3.15-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /app

# Dependencies first. requirements.txt must contain gunicorn, and whitenoise
# if Django itself should serve the static files.
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY . .

# TODO: the package that contains settings.py and wsgi.py
ENV DJANGO_SETTINGS_MODULE=mysite.settings

# Collect static files into STATIC_ROOT at build time. This must work without
# real secrets or a database: the secret key here is a throwaway value that
# exists only during this one RUN instruction.
RUN DJANGO_SECRET_KEY=collectstatic-only python manage.py collectstatic --noinput

RUN useradd --uid 10001 --no-create-home --shell /usr/sbin/nologin appuser
USER appuser

# TODO: OCI labels - GHCR links the package to your repository and shows
# description and license on the package page (see tasks 4 and 6).
# LABEL org.opencontainers.image.title="myapp-backend" \
#       org.opencontainers.image.source="https://github.com/<github-user>/<repository>" \
#       org.opencontainers.image.description="Backend of my project" \
#       org.opencontainers.image.licenses="MIT"

EXPOSE 8000

# TODO: add a lightweight view such as /health/. ALLOWED_HOSTS must contain
# "127.0.0.1", otherwise Django rejects the request with 400 Bad Request.
HEALTHCHECK --interval=10s --timeout=3s --start-period=15s --retries=3 \
    CMD ["python", "-c", "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/health/', timeout=2)"]

# TODO: "mysite.wsgi:application" - adapt to your project name
CMD ["gunicorn", "mysite.wsgi:application", "--bind", "0.0.0.0:8000", "--workers", "3"]
