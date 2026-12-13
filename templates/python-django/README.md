# Vorlage: Django

## Ansatz

Ein Python-Image installiert die Abhängigkeiten, sammelt beim Build die statischen Dateien ein (`collectstatic`) und startet die Anwendung mit **gunicorn**. `manage.py runserver` ist ein Entwicklungsserver und gehört nicht in das Image.

## Settings für Container vorbereiten

Die `settings.py` muss alles, was sich zwischen Umgebungen unterscheidet, aus Umgebungsvariablen lesen, zum Beispiel:

```python
import os

SECRET_KEY = os.environ["DJANGO_SECRET_KEY"]
DEBUG = os.environ.get("DJANGO_DEBUG", "0") == "1"
ALLOWED_HOSTS = os.environ.get("DJANGO_ALLOWED_HOSTS", "localhost,127.0.0.1").split(",")

STATIC_ROOT = BASE_DIR / "staticfiles"

DATABASES = {
    "default": {
        "ENGINE": "django.db.backends.postgresql",
        "HOST": os.environ.get("DB_HOST", "db"),
        "NAME": os.environ.get("DB_NAME", "app"),
        "USER": os.environ.get("DB_USER", "app"),
        "PASSWORD": open(os.environ["DB_PASSWORD_FILE"]).read().strip(),
    }
}
```

Für das Ausliefern der statischen Dateien ist [WhiteNoise](https://whitenoise.readthedocs.io/) die einfachste Lösung: Paket installieren und die Middleware eintragen.

## Migrationen

Migrationen benötigen die Datenbank und laufen daher **nicht** beim Build, sondern beim Start. Eine saubere Lösung in Compose ist ein eigener Dienst, der einmal läuft und sich dann beendet:

```yaml
services:
  migrate:
    build: .
    command: ["python", "manage.py", "migrate", "--noinput"]
    environment:                       # the same variables and secrets as for "app"
      DJANGO_SECRET_KEY: ${DJANGO_SECRET_KEY}
    depends_on:
      db:
        condition: service_healthy

  app:
    build: .
    depends_on:
      migrate:
        condition: service_completed_successfully
```

## Stolpersteine

- `collectstatic` schlägt beim Build fehl, wenn die Settings bereits beim Import eine Datenbankverbindung oder ein echtes Secret erwarten. Lesen Sie Werte daher erst dort, wo sie gebraucht werden, oder geben Sie wie in der Vorlage einen Platzhalterwert nur für diesen Schritt mit.
- `ALLOWED_HOSTS` muss den Hostnamen enthalten, unter dem die Anwendung aufgerufen wird, sowie `127.0.0.1` für den Healthcheck.
- Hochgeladene Dateien (`MEDIA_ROOT`) gehören in ein benanntes Volume, sonst gehen sie mit dem Container verloren.
