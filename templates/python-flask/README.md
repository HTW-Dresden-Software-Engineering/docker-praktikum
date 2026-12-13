# Vorlage: Flask

## Ansatz

Wie bei [FastAPI](../python-fastapi): ein Python-Image ohne Build-Schritt. Statt des Entwicklungsservers (`flask run`) startet **gunicorn** die Anwendung, ein WSGI-Server für den Produktivbetrieb.

## Anpassen

- `gunicorn` in `requirements.txt` aufnehmen.
- `app:app` im `CMD` an Ihr Modul und Ihr Flask-Objekt anpassen (`modul:objekt`). Bei einer Application Factory: `"app:create_app()"`.
- Einen Endpunkt `GET /health` für den Healthcheck ergänzen.
- `SECRET_KEY`, Datenbank-URL usw. aus Umgebungsvariablen lesen, nicht im Code oder Image hinterlegen.

## Stolpersteine

- Der Ordner `instance/` enthält oft lokale Konfiguration oder eine SQLite-Datei und ist deshalb in der `.dockerignore` ausgeschlossen. Wenn Ihre Anwendung dort zur Laufzeit schreibt, binden Sie ein Volume ein und sorgen Sie dafür, dass `appuser` Schreibrechte hat (siehe `3_production.Dockerfile` in den Beispielen bzw. [Aufgabe 4](../../tasks/4/README.md)).
- `--workers` bestimmt, wie viele Anfragen parallel bearbeitet werden. Mehr Worker benötigen mehr Arbeitsspeicher; denken Sie an das Speicherlimit in Compose.
