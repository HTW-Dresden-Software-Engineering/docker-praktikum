# Aufgabe 5: Docker Compose und Volumes

## Lernziele

Nach dieser Aufgabe können Sie

- eine Anwendung aus mehreren Containern in einer `docker-compose.yml` beschreiben
- erklären, welche `docker`-Befehle Compose für Sie ausführt
- Daten mit **benannten Volumes** über Neustarts von Containern hinweg erhalten und **Bind Mounts** für die Entwicklung nutzen
- einen Dienst warten lassen, bis ein anderer tatsächlich bereit ist
- die Ressourcen und die Loggröße eines Containers begrenzen
- Passwörter als **Secrets** statt als Umgebungsvariablen an Container übergeben

Hintergrundlektüre in [Get started with Docker containers](https://docs.docker.com/learn/paths/get-started-with-docker-containers/):
*Keep data with volumes and bind mounts* und *Run a multi-container app with Compose*.

## Arbeitsschritte

### 1. Die Compose-Datei lesen

Öffnen Sie `examples/docker-compose.yml`. Notieren Sie für jeden Block, welchen `docker`-Befehl (oder welche Option) aus Aufgabe 2 er ersetzt: `build`, `image`, `ports`, `environment`, `volumes`, das Netzwerk ...

Führen Sie anschließend `docker compose config` aus und vergleichen Sie die Ausgabe mit der Datei. Was wurde ergänzt?

### 2. Die Anwendung starten

Räumen Sie zuerst die Container und das Netzwerk aus Aufgabe 2 auf, da die Ports 8080 und 8000 sonst noch belegt sind:

```bash
docker rm -f frontend backend; docker network rm user-app
```

```bash
cd examples
docker compose up -d --build
docker compose ps
docker compose logs -f backend      # Strg+C beendet die Anzeige
```

- In welcher Reihenfolge wurden die Container gestartet? Warum wartet das Frontend auf `Healthy` (siehe `depends_on`)?
- Welches Netzwerk hat Compose angelegt (`docker network ls`)? Wie heißen die Container?

### 3. Daten, die erhalten bleiben

1. Legen Sie unter <http://localhost:8080> einige Benutzer an.
2. Führen Sie `docker compose down` und danach `docker compose up -d` aus. Sind die Benutzer noch vorhanden?
3. Führen Sie `docker volume ls` und `docker volume inspect examples_backend-data` aus. Wo liegen die Daten?
4. Führen Sie `docker compose down -v` und anschließend erneut `up -d` aus. Was ist mit den Benutzern passiert?
5. Vergleichen Sie dies mit Schritt 2 aus Aufgabe 2. Worin besteht der Unterschied?

### 4. Bind Mount statt benanntem Volume

Ändern Sie das Volume des Backends in `docker-compose.yml` von `backend-data:/app/data` auf `./python/data:/app/data` und starten Sie die Anwendung erneut.

- Nun sehen Sie die Datenbankdatei `examples/python/data/users.db` auf Ihrem eigenen Rechner.
- Unter **Linux** kann das Backend mit einem Berechtigungsfehler abbrechen. Der Container läuft als Benutzer `10001` (siehe `3_production.Dockerfile`), Ihr Verzeichnis gehört jedoch Ihrem eigenen Benutzer. Wie ließe sich das beheben? Warum funktioniert es mit Docker Desktop (Mac/Windows)?
- Wann ist ein Bind Mount die bessere Wahl, und wann ein benanntes Volume?

Machen Sie die Änderung anschließend rückgängig.

### 5. Experimente

- Ändern Sie Code im Backend und führen Sie `docker compose up -d` aus. Ist Ihre Änderung wirksam? Was müssen Sie stattdessen ausführen?
- Entfernen Sie `condition: service_healthy` aus `depends_on` und starten Sie mit `docker compose down && docker compose up -d` neu. Was ändert sich?
- Setzen Sie `TAG=2.0` in einer Datei `examples/.env` und führen Sie `docker compose build` aus. Welche Images erhalten Sie?

### 6. Ressourcenlimits und Logs

Die Dienste in `examples/docker-compose.yml` haben `deploy.resources.limits` und einen `logging`-Block. Beide verwenden den Anker `x-logging` am Anfang der Datei.

1. Starten Sie die Anwendung und führen Sie `docker stats` aus. Welche Limits sehen Sie?
2. Senken Sie das Speicherlimit des Backends auf `20M` und starten Sie es erneut. Was passiert? Prüfen Sie `docker inspect --format '{{.State.OOMKilled}}' <container>` und `docker compose ps`. Machen Sie die Änderung rückgängig.
3. Wo speichert Docker die Logs eines Containers, und warum ist `max-size` auf einem Server wichtig, der monatelang läuft? (`docker inspect --format '{{.LogPath}}' <container>`)

### 7. Secrets

Passwörter in `environment:` landen in der Compose-Datei (und womöglich in Git) und sind mit `docker inspect` sichtbar.

1. Lesen Sie den Abschnitt [Secrets](../../README.md#secrets) im Cheatsheet.
2. Starten Sie mit Compose eine PostgreSQL-Datenbank. Ihr Passwort muss aus einer **Secret-Datei** stammen (`POSTGRES_PASSWORD_FILE`), und die Daten müssen in einem benannten Volume gespeichert werden.
3. Führen Sie `docker inspect` für den Container aus und suchen Sie nach dem Passwort. Sehen Sie dann im Container nach: `docker compose exec db cat /run/secrets/db_password`.
4. Stellen Sie sicher, dass die Passwortdatei nicht versehentlich committet werden kann.

### 8. Compose für Ihr eigenes Projekt

Schreiben Sie eine `docker-compose.yml` für Ihr eigenes Projekt:

- [ ] Alle Dienste Ihres Projekts starten mit einem einzigen `docker compose up -d --build`.
- [ ] Die Dienste kommunizieren über den **Dienstnamen** miteinander, nicht über `localhost` oder IP-Adressen.
- [ ] Persistente Daten (Datenbank, Uploads ...) werden in einem benannten Volume gespeichert.
- [ ] Einstellungen, die sich zwischen Umgebungen unterscheiden, kommen aus `environment:` / `${VARIABLES}` und nicht aus dem Image.
- [ ] Wenn ein Dienst einen anderen benötigt, der bereit sein muss, verwenden Sie einen Healthcheck + `condition: service_healthy`.
- [ ] Passwörter und Tokens werden als Secrets übergeben und nicht in die Compose-Datei geschrieben.
- [ ] Jeder Dienst hat ein Speicherlimit und eine Log-Rotation.
- [ ] **Zusatzaufgabe:** Ergänzen Sie eine echte Datenbank (z. B. das offizielle `postgres`-Image aus Schritt 7) mit eigenem benannten Volume.

## Abgeschlossen wenn

- [ ] Sie können zeigen, dass die Daten des Beispiels `docker compose down` überstehen und durch `docker compose down -v` gelöscht werden.
- [ ] Ihr eigenes Projekt startet mit `docker compose up -d --build` und erfüllt die obige Checkliste.

## Fragen

1. Warum konnte das Frontend unter Compose `http://backend:8000` erreichen, ohne dass Sie ein Netzwerk angelegt haben?
2. Was ist der Unterschied zwischen `docker compose down`, `docker compose down -v` und `docker compose stop`?
3. Warum garantiert `depends_on` allein nicht, dass eine Datenbank bereit ist, wenn Ihre Anwendung startet?
4. Warum ist eine Secret-Datei für ein Passwort sicherer als eine Umgebungsvariable? Wovor schützt sie nicht?
