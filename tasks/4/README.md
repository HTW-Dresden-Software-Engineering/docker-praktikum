# Aufgabe 4: Multi-Stage-Builds und Best Practices

## Lernziele

Nach dieser Aufgabe können Sie

- mit **Multi-Stage-Builds** Build-Werkzeuge und Testabhängigkeiten aus dem finalen Image heraushalten
- Tests mit `--target` als Teil des Builds ausführen
- einen Container als **Nicht-Root-Benutzer** ausführen
- einen **HEALTHCHECK** hinzufügen und den Health-Status auslesen
- ein Image auf bekannte Schwachstellen **scannen** und seinen Inhalt reduzieren
- ein Image mit **Labels** beschreiben

Hintergrundlektüre: [Shrink your image with multi-stage builds](https://docs.docker.com/learn/content/shrink-your-image-with-multi-stage-builds/).

## Arbeitsschritte

### 1. Die drei Backend-Dockerfiles vergleichen

Die Dateien in `examples/python` bauen aufeinander auf:
`1_base_image.Dockerfile` → `2_multi_stage.Dockerfile` → `3_production.Dockerfile`.

Öffnen Sie sie nebeneinander (z. B. `diff 1_base_image.Dockerfile 2_multi_stage.Dockerfile`) und notieren Sie, was jeder Schritt hinzufügt und warum.

### 2. Tests im Build

```bash
cd examples/python
docker build -f 2_multi_stage.Dockerfile --target test -t backend:test .
docker build -f 2_multi_stage.Dockerfile -t backend:runtime .
```

- Lassen Sie absichtlich einen Test fehlschlagen (ändern Sie einen erwarteten Wert in `unit_tests.py`) und führen Sie beide Befehle erneut aus. Welcher Build schlägt fehl, welcher nicht? Warum? (Hinweis: der Kommentar am Anfang des Dockerfiles.)
- Prüfen Sie, dass pytest **nicht** im Runtime-Image enthalten ist: `docker run --rm backend:runtime pip list`.
- Machen Sie Ihre Änderung am Test rückgängig.

### 3. Nicht-Root-Benutzer und Healthcheck

```bash
docker build -f 1_base_image.Dockerfile  -t backend:v1 .
docker build -f 3_production.Dockerfile  -t backend:v3 .
docker run --rm backend:v1 id
docker run --rm backend:v3 id
docker run -d --name backend-v3 -p 8000:8000 backend:v3
docker ps          # die Spalte STATUS einige Sekunden lang beobachten
```

- Was bedeutet der Übergang von `(health: starting)` zu `(healthy)`? Woher stammt die Prüfung?
- Versetzen Sie den Container in einen fehlerhaften Zustand, z. B. mit `docker exec backend-v3 sh -c 'chmod 000 /app/data'`, und beobachten Sie `docker ps`. Entfernen Sie den Container anschließend.
- Warum verwendet der Healthcheck Python statt `curl`?

### 4. Das Frontend

`examples/vuejs/1_base_image.Dockerfile` ist ebenfalls ein Multi-Stage-Build.

- Vergleichen Sie die Größe des finalen Images mit der Größe der `build-stage` (`docker build --target build-stage -t frontend:build ...`). Worauf ist der Unterschied zurückzuführen?
- **Zusatzaufgabe:** Lassen Sie das Frontend als Nicht-Root-Benutzer laufen. Hinweis: Das Image [`nginx/nginx-unprivileged`](https://hub.docker.com/r/nginx/nginx-unprivileged) läuft als normaler Benutzer und lauscht deshalb auf Port 8080, da Ports unter 1024 Root-Rechte erfordern. Was müssen Sie im Dockerfile, im nginx-Template und bei `docker run -p` anpassen?

### 5. Auf Schwachstellen scannen

Images enthalten ein Betriebssystem und viele Bibliotheken. Scanner gleichen diese mit Datenbanken bekannter Schwachstellen (CVEs) ab. Siehe auch [Image-Sicherheit](../../README.md#image-sicherheit) im Cheatsheet.

#### Beispiel: Ein Image mit Trivy scannen

[Trivy](https://trivy.dev) ist ein Open-Source-Scanner. Er läuft als Container, sodass Sie nichts installieren müssen, und benötigt kein Benutzerkonto. (Die Alternative `docker scout cves` erfordert eine Anmeldung bei Docker Hub.)

Der Trivy-Container hat keinen Zugriff auf die Images auf Ihrem Rechner. Exportieren Sie das Image daher zunächst in eine Datei und binden Sie das Verzeichnis mit dieser Datei in den Container ein:

```bash
cd examples/python
docker build -f 3_production.Dockerfile -t backend:v3 .
docker save backend:v3 -o backend-v3.tar

docker run --rm \
  -v "$PWD":/scan \
  -v trivy-cache:/root/.cache \
  aquasec/trivy:0.77.0 image --input /scan/backend-v3.tar \
    --scanners vuln --severity HIGH,CRITICAL

rm backend-v3.tar
```

- `-v "$PWD":/scan` bindet das aktuelle Verzeichnis ein, damit Trivy die `.tar`-Datei lesen kann (PowerShell: `-v "${PWD}:/scan"`).
- `-v trivy-cache:/root/.cache` speichert die Schwachstellendatenbank von Trivy in einem benannten Volume. Beim ersten Scan wird sie heruntergeladen (ca. 150 MB), spätere Scans verwenden sie wieder. Entfernen Sie das Volume nach Abschluss der Aufgabe mit `docker volume rm trivy-cache` (es wächst auf 1–2 GB an).
- `--scanners vuln` sucht ausschließlich nach Schwachstellen. Standardmäßig durchsucht Trivy das Image zusätzlich nach versehentlich enthaltenen Geheimnissen (Passwörter, Schlüssel), was länger dauert.
- `--severity HIGH,CRITICAL` blendet weniger schwerwiegende Befunde aus.
- Löschen Sie die `.tar`-Datei anschließend. Bliebe sie im Verzeichnis liegen, würde sie bei jedem Build als Teil des Build-Kontexts an Docker übertragen.

Images aus einer Registry lassen sich ohne `docker save` direkt scannen. Trivy lädt sie selbst herunter:

```bash
docker run --rm -v trivy-cache:/root/.cache aquasec/trivy:0.77.0 image \
  --scanners vuln --severity HIGH,CRITICAL python:3.15-slim
```

**Die Ausgabe lesen:** Zuerst listet ein *Report Summary* jeden gescannten Teil des Images (das Betriebssystem, z. B. `debian 13.8`, sowie jedes Python-Paket) mit der Anzahl seiner Befunde auf. Danach folgt für jeden Teil mit Befunden eine eigene Tabelle:

| Spalte | Bedeutung |
| --- | --- |
| Library | Das betroffene Paket |
| Vulnerability | Kennung der Schwachstelle (`CVE-...`, `GHSA-...`) mit einem Link zu den Details |
| Severity | `LOW` … `CRITICAL` |
| Status | `fixed`: Es gibt eine korrigierte Version. `affected`: Noch keine Korrektur verfügbar. `fix_deferred`: Die Distribution hat die Korrektur zurückgestellt. `will_not_fix`: Es ist keine Korrektur geplant (oft, weil die Schwachstelle in der Praxis nicht ausnutzbar ist) |
| Installed Version / Fixed Version | Die im Image enthaltene Version bzw. die Version, ab der das Problem behoben ist |

#### Ihre Aufgabe

1. Scannen Sie `backend:v1` und `backend:v3` (nur `HIGH` und `CRITICAL`) wie im obigen Beispiel.
2. Woher stammen die Befunde: aus den Abhängigkeiten Ihrer Anwendung, aus den Python-Werkzeugen oder aus dem Debian-Basissystem?
3. `3_production.Dockerfile` entfernt `pip` aus dem finalen Image. Kommentieren Sie diese Zeile aus, bauen Sie neu und scannen Sie erneut. Was ändert sich? Warum wird das Image nicht kleiner?
4. Scannen Sie einmal mit und einmal ohne `--ignore-unfixed`. Worin besteht der Unterschied, und bei welchen Befunden können Sie tatsächlich etwas unternehmen?
5. **Zusatzaufgabe:** Scannen Sie `python:3.15-alpine` und `python:3.15-slim` direkt aus der Registry (zweites Beispiel oben) und vergleichen Sie die Anzahl der Befunde.

### 6. Labels

`3_production.Dockerfile` enthält `LABEL`-Anweisungen. Zeigen Sie diese mit `docker image inspect backend:v3 --format '{{json .Config.Labels}}'` an. Ändern Sie `org.opencontainers.image.source` auf die URL Ihres Forks (Sie benötigen sie in Aufgabe 6).

### 7. Auf Ihr eigenes Projekt anwenden

Verbessern Sie das Dockerfile aus Aufgabe 3:

- [ ] Multi-Stage: Build-Werkzeuge und Entwicklungsabhängigkeiten sind nicht im finalen Image enthalten (sofern Ihr Projekt einen Build-Schritt hat).
- [ ] Tests lassen sich im Build mit `--target test` ausführen (sofern Ihr Projekt Tests hat).
- [ ] Der Container läuft nicht als Root.
- [ ] Es gibt einen `HEALTHCHECK`, der mit den in Ihrem Image verfügbaren Werkzeugen funktioniert.
- [ ] Konfiguration, die sich zwischen Umgebungen unterscheidet (URLs, Zugangsdaten), wird zur **Laufzeit** über Umgebungsvariablen gesetzt und nicht fest ins Image eingebaut.
- [ ] Ein Scan zeigt keine `CRITICAL`-Schwachstellen, für die bereits eine Korrektur existiert (`--ignore-unfixed`), oder Sie können begründen, warum doch.
- [ ] Das Image hat mindestens die OCI-Labels `title` und `source`.

## Abgeschlossen wenn

- [ ] Sie können erklären, was jedes der drei Backend-Dockerfiles hinzufügt.
- [ ] Ihr eigenes Image erfüllt die obige Checkliste, und `docker ps` zeigt es als `(healthy)` an.

## Fragen

1. Was gelangt bei einem Multi-Stage-Build in das finale Image, und was nicht?
2. Warum stellt der Betrieb als Root in einem Container ein Risiko dar, obwohl der Container isoliert ist?
3. Ein Healthcheck meldet `healthy`. Bedeutet das, dass die Anwendung korrekt funktioniert? Was prüft Ihr Healthcheck tatsächlich?
4. Ihr Scanner meldet 50 Schwachstellen in einem Image, das Sie vor einem halben Jahr gebaut und seitdem nicht verändert haben. Wie ist das möglich, und wie gehen Sie vor?
