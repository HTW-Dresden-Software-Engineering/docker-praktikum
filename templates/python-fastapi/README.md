# Vorlage: FastAPI

## Ansatz

FastAPI benötigt keinen Build-Schritt. Ein Python-Image installiert die Abhängigkeiten aus `requirements.txt` und startet die Anwendung mit **uvicorn**. Die Beispielanwendung in [`examples/python`](../../examples/python) folgt demselben Ansatz; die drei Dockerfiles dort zeigen, wie Tests, Healthcheck und Nicht-Root-Benutzer schrittweise hinzukommen.

## Anpassen

- **Code-Struktur:** `COPY app/ ./app/` und `app.main:app` im `CMD` an Ihre Verzeichnisse anpassen.
- **Abhängigkeiten:** `requirements.txt` sollte feste Versionen enthalten (z. B. mit `pip-compile` aus einer `requirements.in` erzeugt).
- **Healthcheck:** Einen Endpunkt wie `GET /health` ergänzen, der schnell antwortet.
- **Konfiguration:** Datenbank-URL o. Ä. aus Umgebungsvariablen lesen, z. B. mit `os.environ` oder `pydantic-settings`.

## Varianten

- **uv statt pip:** Kopieren Sie `pyproject.toml` und `uv.lock` und installieren Sie mit `uv sync --locked --no-dev`. Die [uv-Dokumentation zu Docker](https://docs.astral.sh/uv/guides/integration/docker/) zeigt das Vorgehen.
- **Poetry:** Analog mit `pyproject.toml` und `poetry.lock`; Poetry selbst gehört dann in eine Build-Stage.
- **Tests im Build:** Eine zusätzliche Stage `test` mit den Entwicklungsabhängigkeiten, siehe [Aufgabe 4](../../tasks/4/README.md).
- **Mehrere Worker:** `--workers 4` an uvicorn anhängen, oder die Anwendung im Compose-Setup mehrfach starten.

## Stolpersteine

- Pakete mit C-Erweiterungen (z. B. `psycopg` ohne `[binary]`, `mysqlclient`) benötigen beim Installieren einen Compiler. Verwenden Sie die Binary-Variante oder installieren Sie die Build-Werkzeuge in einer eigenen Build-Stage.
- Die Datenbank ist im Container unter ihrem **Dienstnamen** erreichbar (z. B. `db`), nicht unter `localhost`.
- Für die Entwicklung mit automatischem Neuladen (`--reload`) siehe [Aufgabe 7](../../tasks/7/README.md); in das Produktions-Image gehört `--reload` nicht.
