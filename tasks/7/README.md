# Aufgabe 7: Entwickeln mit Containern

## Lernziele

Nach dieser Aufgabe können Sie

- eine Anwendung entwickeln, während sie in Containern läuft, mit automatischem Neuladen
- den Unterschied zwischen einem **Entwicklungs-** und einem **Produktions-Setup** derselben Anwendung erklären
- `docker compose watch` verwenden und zwischen `sync` und `rebuild` wählen
- beurteilen, wann sich ein Bind Mount für die Entwicklung eignet und wann nicht

## Hintergrund

Bisher bedeutete jede Codeänderung: Image neu bauen, Container ersetzen. Für die Produktion ist das richtig, beim Programmieren aber zu langsam. In der Entwicklung möchten Sie:

- die Werkzeuge des Projekts (Python, Node.js, pnpm ...) **im Container** haben, damit niemand sie lokal in der passenden Version installieren muss
- Ihre Codeänderungen **innerhalb einer Sekunde im laufenden Container** sehen
- einen Server, der automatisch neu lädt (`uvicorn --reload`, Hot Module Replacement von Vite)

Lesen Sie den Abschnitt [Entwicklung mit `watch`](../../README.md#entwicklung-mit-watch) im Cheatsheet.

## Arbeitsschritte

### 1. Das Entwicklungs-Setup starten

```bash
cd examples
docker compose down                              # das Produktions-Setup verwendet dieselben Ports
docker compose -f compose.dev.yaml watch
```

Lassen Sie dieses Terminal geöffnet. Es zeigt die Logs und jede Synchronisation an.

- Frontend (Vite-Entwicklungsserver): <http://localhost:5173>
- Backend (mit `--reload`): <http://localhost:8000/docs>

### 2. Code im laufenden Betrieb ändern

1. Ändern Sie den Titel in `vuejs/src/App.vue`. Beobachten Sie Terminal und Browser. Mussten Sie die Seite neu laden?
2. Fügen Sie in `python/main.py` einen neuen Endpunkt hinzu, z. B. `GET /users/count`. Sehen Sie sich das Terminal an: Was passiert im Backend-Container? Testen Sie den Endpunkt.
3. Fügen Sie dem Backend eine Abhängigkeit hinzu (tragen Sie sie in `requirements.in` ein und erzeugen Sie `requirements.txt` neu, wie in `requirements.in` beschrieben). Was macht Compose jetzt, und warum genügt hier kein `sync`?

### 3. Entwicklung und Produktion vergleichen

Legen Sie `examples/compose.dev.yaml` neben `examples/docker-compose.yml` und beantworten Sie:

| | `docker-compose.yml` | `compose.dev.yaml` |
| --- | --- | --- |
| Welche Stage des Dockerfiles wird verwendet (`target`)? | | |
| Welcher Prozess liefert das Frontend aus? | | |
| Wie erreicht der Browser die API (URL, Proxy oder CORS)? | | |
| Läuft als Nicht-Root? Healthcheck? | | |
| Wie gelangen Codeänderungen in den Container? | | |

Warum benötigt das Backend in `compose.dev.yaml` die Variable `CORS_ORIGINS`, das Produktions-Setup dagegen nicht?

### 4. Bind Mount statt `watch`

`watch` kopiert Dateien *in* den Container. Die ältere Alternative ist ein **Bind Mount** des Quellcodeverzeichnisses.

1. Kopieren Sie `compose.dev.yaml` nach `compose.bind.yaml` und ersetzen Sie den `develop:`-Block des Backends durch einen Bind Mount: `./python:/app`.
2. Starten Sie mit `docker compose -f compose.bind.yaml up`, ändern Sie `main.py` und prüfen Sie, ob der Server neu lädt.
3. Wo landet die SQLite-Datei jetzt? Warum?
4. Was würde schiefgehen, wenn Sie dasselbe für das Frontend täten (`./vuejs:/app`)? Hinweis: Wo befinden sich die `node_modules` des Containers, und für welches Betriebssystem wurden sie installiert?

### 5. Ihr eigenes Projekt

- [ ] Ihr Projekt hat ein Entwicklungs-Setup (z. B. `compose.dev.yaml`), das alles mit einem einzigen Befehl startet.
- [ ] Codeänderungen sind innerhalb weniger Sekunden wirksam, ohne manuellen Neubau.
- [ ] Eine Änderung der Abhängigkeiten löst einen Neubau aus.
- [ ] Das Produktions-Setup bleibt unverändert: keine Entwicklungsserver, kein automatisches Neuladen, keine eingebundenen Quellcodeverzeichnisse.

## Abgeschlossen wenn

- [ ] Sie können Frontend- und Backend-Code des Beispiels ändern und das Ergebnis sehen, ohne etwas von Hand neu zu starten.
- [ ] Ihre Tabelle aus Schritt 3 ist vollständig.
- [ ] Ihr eigenes Projekt hat ein funktionierendes Entwicklungs-Setup.

## Fragen

1. Was ist der Unterschied zwischen den Aktionen `sync` und `rebuild` von `docker compose watch`?
2. Warum sollte das Produktions-Image weder den Entwicklungsserver noch `--reload` enthalten?
3. Bind Mount oder `watch`: Was würden Sie für ein Projekt mit einem `node_modules`-Verzeichnis verwenden, und warum?
