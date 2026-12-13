# Aufgabe 3: Ein eigenes Dockerfile schreiben

## Lernziele

Nach dieser Aufgabe können Sie

- ein Dockerfile für eine eigene Anwendung schreiben
- die Anweisungen im Dockerfile so anordnen, dass der **Layer-Cache** das erneute Bauen beschleunigt
- unerwünschte Dateien mit `.dockerignore` aus dem Image heraushalten
- herausfinden, warum ein Image groß ist, und es verkleinern

Hintergrundlektüre im Docker-Lernpfad [Build and share your own images](https://docs.docker.com/learn/paths/build-and-share-your-own-images/):
*Write your first Dockerfile* und *How image layers and the build cache work*.

## Arbeitsschritte

### 1. Experimente mit dem Layer-Cache (Beispiel-Backend)

Arbeiten Sie im Verzeichnis `examples/python`.

1. Bauen Sie das Image zweimal hintereinander und vergleichen Sie die Dauer:

   ```bash
   docker build -t cache-test -f 1_base_image.Dockerfile .
   ```

   Bei welchen Schritten erscheint beim zweiten Mal `CACHED`?

2. Ändern Sie etwas in `main.py` (z. B. den Text in `read_root`) und bauen Sie erneut. Welche Schritte werden erneut ausgeführt?
3. Kopieren Sie nun das Dockerfile nach `bad.Dockerfile` und ändern Sie die Reihenfolge: Setzen Sie `COPY main.py .` **vor** `RUN pip install ...`. Ändern Sie `main.py` erneut und bauen Sie mit `bad.Dockerfile`. Was ist anders, und warum?
4. Führen Sie `docker image history cache-test` aus. Welcher Layer ist der größte?

### 2. Basis-Images und Image-Größe

Bauen Sie das Backend mit verschiedenen Basis-Images und vergleichen Sie die Größen mit `docker images`. Ändern Sie dazu die `FROM`-Zeile und entfernen Sie den Teil `@sha256:...`:

- `python:3.15`
- `python:3.15-slim`
- `python:3.15-alpine`

Funktioniert die Anwendung mit jeder Variante? Was geht bei den kleineren Images verloren (probieren Sie `docker run --rm -it <image> bash`)?

### 3. `.dockerignore`

1. Erzeugen Sie in `examples/python` eine große Platzhalterdatei, z. B. `mkdir -p data && dd if=/dev/zero of=data/big.bin bs=1m count=200` (Linux: `bs=1M`).
2. Ändern Sie das Dockerfile so, dass es `COPY . .` statt `COPY main.py .` verwendet, bauen Sie es und achten Sie in der Ausgabe auf die Zeile `transferring context`.
3. Entfernen Sie `data/` aus `.dockerignore`, bauen Sie erneut und vergleichen Sie. Fügen Sie die Zeile anschließend wieder ein und löschen Sie die Platzhalterdatei.
4. Nennen Sie drei Arten von Dateien, die **niemals** in ein Image gelangen sollten.

### 4. Ein Dockerfile für Ihr eigenes Projekt

Schreiben Sie ein Dockerfile für Ihr eigenes Projekt (Frontend, Backend oder beides). Sie können mit `docker init` einen ersten Entwurf erzeugen, müssen aber jede Zeile davon lesen und verstehen.

Anforderungen:

- [ ] Das Image baut die Anwendung (falls ein Build-Schritt nötig ist) und führt sie aus.
- [ ] Abhängigkeiten werden installiert, **bevor** der Quellcode kopiert wird, sodass Codeänderungen keine Neuinstallation auslösen.
- [ ] Abhängigkeiten werden aus einem Lockfile installiert (`package-lock.json` / `pnpm-lock.yaml` / `requirements.txt` mit festen Versionen ...).
- [ ] Es gibt eine `.dockerignore`, die mindestens Abhängigkeiten, Build-Ausgaben, `.git` sowie lokale Konfiguration und Geheimnisse wie `.env` ausschließt.
- [ ] `EXPOSE` dokumentiert den Port, und `CMD` verwendet die JSON-Form `["...", "..."]`.
- [ ] Das Image trägt einen aussagekräftigen Namen und eine Version als Tag, z. B. `myapp-backend:1.0`.

## Abgeschlossen wenn

- [ ] Sie können die Ergebnisse des Cache-Experiments aus Schritt 1 erklären.
- [ ] Ihr eigenes Projekt lässt sich mit `docker build` + `docker run` bauen und ausführen und erfüllt die obigen Anforderungen.

## Fragen

1. Warum beeinflusst die Reihenfolge der `COPY`- und `RUN`-Anweisungen die Build-Geschwindigkeit?
2. Ihr Image ist 1 GB groß. Nennen Sie drei Dinge, die Sie prüfen oder ändern könnten.
3. Das Beispiel legt sein Basis-Image über einen Digest fest (`python:3.15-slim@sha256:...`). Welchen Vorteil hat das gegenüber `python:3.15-slim` allein, und welchen Nachteil?
