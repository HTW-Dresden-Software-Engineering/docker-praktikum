# Praktikum Docker

Repository für das Docker-Praktikum an der Hochschule für Angewandte Wissenschaften.

Forken Sie dieses Repository zunächst in Ihr eigenes GitHub-Konto. Klonen Sie anschließend Ihren Fork auf Ihren Rechner, um die Aufgaben zu bearbeiten.

## Inhaltsverzeichnis

- [Quickstart](#quickstart)
- [Voraussetzungen](#voraussetzungen)
- [Grundlagen](#grundlagen)
- [Beispiele](#beispiele)
- [Vorlagen](#vorlagen)
- [Aufgaben](#aufgaben)
- [Cheatsheet](#cheatsheet)
  - [Konzepte im Überblick](#konzepte-im-überblick)
  - [Dockerfile-Anweisungen](#dockerfile-anweisungen)
  - [Container](#container)
  - [Images und Builds](#images-und-builds)
  - [Image-Sicherheit](#image-sicherheit)
  - [Registries](#registries)
  - [Netzwerke](#netzwerke)
  - [Volumes](#volumes)
  - [Docker Compose](#docker-compose)
  - [Aufräumen](#aufräumen)
  - [Fehlerbehebung](#fehlerbehebung)

## Quickstart

### Ihre Aufgabe im Praktikum

Im Praktikum containerisieren Sie **Ihre eigene Anwendung**:

1. Sie schreiben ein **Dockerfile** für Ihre Anwendung.
2. Sie schreiben eine **`compose.yaml`**, die Ihre Anwendung zusammen mit allen Diensten startet, die sie benötigt, zum Beispiel eine Datenbank, Frontend / Backend Trennung oder Hilfs-Services.
3. Sie laden Ihre Images in die **GitHub Container Registry (GHCR)** hoch, sodass andere sie ohne Ihren Code ausführen können.

Die [Aufgaben 1–7](#aufgaben) bilden einen Lernpfad und dienen als Nachschlagewerk. Sie führen anhand einer Beispielanwendung Schritt für Schritt an alle Konzepte heran, die Sie dafür benötigen. Bearbeiten Sie sie in dem Umfang, in dem Sie sie für Ihr Projekt brauchen.

### In sechs Schritten zum Ziel

**1. Installation prüfen** (siehe [Voraussetzungen](#voraussetzungen))

```bash
docker version
docker compose version
docker run --rm hello-world
```

**2. Die Beispielanwendung starten**, um zu sehen, wie das fertige Ergebnis aussieht:

```bash
cd examples
docker compose up -d --build
# open http://localhost:8080
docker compose down
```

**3. Ein eigenes Dockerfile für Ihre Anwendung schreiben**

Legen Sie im Wurzelverzeichnis Ihres Projekts ein `Dockerfile` und eine `.dockerignore` an. Das Dockerfile schreiben Sie selbst, passend zu Ihrem Projekt. Orientierung bieten die [Vorlagen](templates) für häufig verwendete Frameworks. Sie zeigen jeweils den bewährten Ansatz und typische Stolpersteine:

| Framework | Vorlage |
| --- | --- |
| FastAPI, Flask, Django | [`python-fastapi`](templates/python-fastapi), [`python-flask`](templates/python-flask), [`python-django`](templates/python-django) |
| Express / Node.js-Backend | [`node-express`](templates/node-express) |
| Vue.js, React, Svelte, Angular (SPA) | [`vite-spa`](templates/vite-spa) |
| Nuxt, Next.js | [`nuxt`](templates/nuxt), [`nextjs`](templates/nextjs) |
| Spring Boot | [`java-spring-boot`](templates/java-spring-boot) |

Übernehmen Sie nur Zeilen, die Sie erklären können. Stellen, die Sie anpassen müssen, sind mit `TODO` markiert. Weitere Hilfen sind `docker init`, das einen ersten Entwurf erzeugt, und das kommentierte [Beispiel für ein vollständiges Dockerfile](#beispiel-für-ein-vollständiges-dockerfile) im Cheatsheet.

```bash
docker build -t myapp:1.0 .
docker run --rm -p 3000:3000 myapp:1.0
```

**4. Ihre Anwendung und die Datenbank mit Compose beschreiben**

Ein Ausgangspunkt für eine `compose.yaml` mit PostgreSQL als Hilfsdienst. Passen Sie Ports, Variablennamen und Image an Ihre Anwendung an. Ausschnitte für MariaDB/MySQL, MongoDB und Redis finden Sie unter [`templates/compose`](templates/compose).

```yaml
services:
  app:
    build: .
    image: myapp:1.0
    ports:
      - "3000:3000"
    environment:
      DB_HOST: db                    # the service name, not localhost
      DB_PORT: "5432"
      DB_NAME: app
      DB_USER: app
      DB_PASSWORD_FILE: /run/secrets/db_password
    secrets:
      - db_password
    depends_on:
      db:
        condition: service_healthy   # start only when the database accepts connections

  db:
    image: postgres:19-alpine
    environment:
      POSTGRES_DB: app
      POSTGRES_USER: app
      POSTGRES_PASSWORD_FILE: /run/secrets/db_password
    secrets:
      - db_password
    volumes:
      - db-data:/var/lib/postgresql  # the data survives docker compose down
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U app -d app"]
      interval: 5s
      retries: 10

volumes:
  db-data:

secrets:
  db_password:
    file: ./db_password.txt          # keep this file out of Git!
```

Ihre Anwendung erreicht die Datenbank unter dem Hostnamen `db` und liest das Passwort aus der Datei, auf die `DB_PASSWORD_FILE` verweist. Die Datenbank veröffentlicht keinen Port, da nur Ihre Anwendung auf sie zugreifen muss.

**5. Starten und prüfen**

```bash
echo "a-long-random-password" > db_password.txt
echo "db_password.txt" >> .gitignore
docker compose up -d --build
docker compose ps                    # both services running, db "healthy"?
docker compose logs -f app
```

**6. Images in die GitHub Container Registry hochladen**

Die fertigen Images laden Sie in die GitHub Container Registry (`ghcr.io`) hoch. Melden Sie sich dazu mit einem Personal Access Token (Scope `write:packages`) an, tragen Sie in der `compose.yaml` Image-Namen der Form `ghcr.io/<github-user>/<image>:<tag>` ein (kleingeschrieben) und stellen Sie die Pakete auf GitHub anschließend auf *Public*. Die einzelnen Schritte beschreibt [Aufgabe 6](tasks/6/README.md).

```bash
docker login ghcr.io -u <github-user>     # password: your personal access token
docker compose build
docker compose push
```

Versehen Sie Ihre Images mit **OCI-Labels**. GitHub liest sie aus: `org.opencontainers.image.source` verknüpft das Paket mit Ihrem Repository, `description` und `licenses` erscheinen auf der Paketseite.

```dockerfile
LABEL org.opencontainers.image.source="https://github.com/<github-user>/<repository>" \
      org.opencontainers.image.description="Backend of my project" \
      org.opencontainers.image.licenses="MIT"
```

### Wo finde ich was?

| Thema | Aufgabe | Cheatsheet |
| --- | --- | --- |
| Grundbegriffe: Image, Container, Ports | [Aufgabe 1](tasks/1/README.md), [Aufgabe 2](tasks/2/README.md) | [Konzepte im Überblick](#konzepte-im-überblick), [Container](#container) |
| Dockerfile schreiben, Layer-Cache, `.dockerignore` | [Aufgabe 3](tasks/3/README.md) | [Dockerfile-Anweisungen](#dockerfile-anweisungen) |
| Kleine, sichere Images: Multi-Stage, Nicht-Root, Healthcheck | [Aufgabe 4](tasks/4/README.md) | [Image-Sicherheit](#image-sicherheit) |
| Compose, Datenbank, Volumes, Secrets | [Aufgabe 5](tasks/5/README.md) | [Docker Compose](#docker-compose), [Volumes](#volumes) |
| Images teilen und auf anderen Rechnern ausführen | [Aufgabe 6](tasks/6/README.md) | [Registries](#registries) |
| Entwickeln im Container mit automatischem Neuladen | [Aufgabe 7](tasks/7/README.md) | [Entwicklung mit `watch`](#entwicklung-mit-watch) |
| Etwas funktioniert nicht | | [Fehlerbehebung](#fehlerbehebung) |

Die Checklisten unter „Ihr eigenes Projekt“ in den Aufgaben 3, 4 und 5 beschreiben, was ein gutes Dockerfile und eine gute Compose-Datei ausmacht.

## Voraussetzungen

- [Docker Desktop](https://docs.docker.com/get-docker/) (Windows, macOS) oder Docker Engine mit dem Compose-Plugin (Linux)
- Git und ein GitHub-Konto
- Zum Ausführen der Beispiele ohne Docker: Python 3 und Node.js mit pnpm (siehe [`examples/README.md`](examples/README.md))

Prüfen Sie Ihre Installation mit `docker version` und `docker compose version`.

## Grundlagen

Die Folien [`basics/docker-theorie.pdf`](basics/docker-theorie.pdf) (Quelle: [`docker-theorie.pptx`](basics/docker-theorie.pptx)) behandeln die Theorie: was Container sind, wie Docker funktioniert und alle Konzepte, die in den Aufgaben vorkommen.

## Beispiele

Das Verzeichnis [`examples`](examples) enthält eine kleine Benutzerverwaltung: ein Python-Backend mit **FastAPI** und ein Frontend mit **Vue.js** sowie eine `docker-compose.yml`, die beide startet. Die Aufgaben bauen auf dieser Anwendung auf. Siehe [`examples/README.md`](examples/README.md).

## Vorlagen

Das Verzeichnis [`templates`](templates) enthält Ausgangspunkte für Dockerfiles häufig verwendeter Frameworks (FastAPI, Flask, Django, Express, Vue.js/React, Nuxt, Next.js, Spring Boot) sowie Compose-Ausschnitte für Hilfsdienste wie PostgreSQL, MariaDB, MongoDB und Redis. Siehe [`templates/README.md`](templates/README.md).

## Aufgaben

Jede Aufgabe hat ein eigenes Verzeichnis mit einer README.md, die die Lernziele, die Arbeitsschritte und die Kriterien unter „Abgeschlossen wenn“ enthält. Die Aufgaben bilden einen Lernpfad und dienen als Nachschlagewerk für Ihr eigenes Projekt (siehe [Quickstart](#quickstart)). Wenn Sie neu bei Docker sind, bearbeiten Sie sie am besten in der vorgegebenen Reihenfolge, da jede Aufgabe auf der vorherigen aufbaut.

| Nr. | Aufgabe | Konzepte |
| --- | --- | --- |
| 1 | [Docker kennenlernen](tasks/1/README.md) | Images vs. Container, `docker run`, Ports |
| 2 | [Beispiele mit der Docker CLI `docker` allein ausführen](tasks/2/README.md) | Build, Run, Logs, Exec, Netzwerke und Container-DNS, Konfiguration zur Build-Zeit vs. zur Laufzeit |
| 3 | [Ein eigenes Dockerfile schreiben](tasks/3/README.md) | Dockerfile-Anweisungen, Layer-Cache, `.dockerignore`, Image-Größe |
| 4 | [Multi-Stage-Builds und Best Practices](tasks/4/README.md) | Multi-Stage-Builds, Build-Targets, Nicht-Root-Benutzer, Healthchecks, Schwachstellenscans, Labels |
| 5 | [Docker Compose und Volumes](tasks/5/README.md) | Compose, benannte Volumes vs. Bind Mounts, `depends_on` mit Healthchecks, Ressourcenlimits, Logging, Secrets |
| 6 | [Arbeiten mit Registries](tasks/6/README.md) | Tags, Digests, Push und Pull, Multi-Plattform-Images |
| 7 | [Entwickeln mit Containern](tasks/7/README.md) | Entwicklungs- vs. Produktions-Setup, `docker compose watch`, Hot Reload, Bind Mounts für die Entwicklung |

## Cheatsheet

Die wichtigsten Docker-Befehle und -Optionen für dieses Praktikum. Es handelt sich nicht um eine vollständige Referenz: Alle Details finden Sie unter `docker <command> --help` und in der [Docker-Dokumentation](https://docs.docker.com/reference/).

In den Beispielen sind `my_container`, `my_image` und ähnliche Namen Platzhalter für Ihre eigenen Namen.

### Konzepte im Überblick

| Begriff | Bedeutung |
| --- | --- |
| **Image** | Schreibgeschützte Vorlage für Container: ein Dateisystem plus Metadaten (Standardbefehl, Ports, Umgebung ...). Wird aus einem Dockerfile gebaut. |
| **Container** | Eine laufende (oder gestoppte) Instanz eines Images. Erhält einen eigenen beschreibbaren Layer, der **zusammen mit dem Container gelöscht** wird. |
| **Layer** | Jede `RUN`-, `COPY`- und `ADD`-Anweisung erzeugt einen Layer. Unveränderte Layer werden aus dem **Build-Cache** übernommen, statt neu gebaut zu werden. |
| **Build-Kontext** | Die Dateien, die beim Bauen an Docker übertragen werden (der `.` in `docker build .`). `COPY` sieht nur diese Dateien. |
| **Registry** | Server, der Images speichert, z. B. Docker Hub oder `ghcr.io`. |
| **Tag** | Lesbarer Name für eine Image-Version, z. B. `1.0` oder `latest`. Er kann jederzeit auf ein anderes Image verschoben werden. |
| **Digest** | `sha256:...`-Hashwert eines Images. Er verweist immer auf genau dasselbe Image. |
| **Volume** | Von Docker verwalteter Speicher, der unabhängig von Containern existiert. Wird für Daten verwendet, die erhalten bleiben müssen. |
| **Bind Mount** | Ein Verzeichnis Ihres Rechners, das in einen Container eingebunden wird. |
| **Netzwerk** | Verbindet Container. In einem benutzerdefinierten Netzwerk erreichen sich Container gegenseitig über ihren Namen. |

### Dockerfile-Anweisungen

#### `FROM <image>[:<tag>] [AS <name>]`

Legt das Basis-Image fest. Jedes Dockerfile beginnt damit. Verwenden Sie einen konkreten Tag statt `latest` und bevorzugen Sie kleine Varianten (`-slim`, `-alpine`).

```dockerfile
FROM ubuntu:26.04
FROM node:26-alpine
FROM python:3.15-slim@sha256:08a4...   # pinned by digest: always exactly the same image
```

Jedes `FROM` beginnt eine neue **Stage**. Mit `AS <name>` lassen sich Multi-Stage-Images bauen: In einer Stage wird gebaut, und nur das Ergebnis wird in eine kleine finale Stage kopiert. Das finale Image ist die letzte Stage.

```dockerfile
FROM node:26-alpine AS build
WORKDIR /app
COPY . .
RUN npm ci && npm run build

FROM nginx:stable-alpine
COPY --from=build /app/dist /usr/share/nginx/html
```

#### `RUN <command>`

Führt während des Builds einen Befehl aus und speichert das Ergebnis als neuen Layer.

```dockerfile
# update + install + clean up in ONE instruction: separate RUNs would keep the package lists in the image
RUN apt-get update \
    && apt-get install -y --no-install-recommends curl \
    && rm -rf /var/lib/apt/lists/*
RUN npm ci
```

#### `COPY [--chown=<user>] [--from=<stage>] <src> <dest>`

Kopiert Dateien aus dem Build-Kontext (oder mit `--from` aus einer anderen Stage) in das Image.

```dockerfile
COPY package.json package-lock.json ./
COPY --chown=node:node . .
COPY --from=build /app/dist /usr/share/nginx/html
```

#### `ADD <src> <dest>`

Wie `COPY`, kann aber zusätzlich lokale tar-Archive entpacken und URLs herunterladen. Bevorzugen Sie `COPY`, sofern Sie keine dieser Funktionen benötigen, da sein Verhalten besser vorhersagbar ist.

```dockerfile
ADD https://example.com/file.tar.gz /tmp/
```

#### `WORKDIR <path>`

Legt das Arbeitsverzeichnis für die folgenden Anweisungen und für den laufenden Container fest. Legt das Verzeichnis an, falls es nicht existiert. Verwenden Sie es anstelle von `RUN cd ...`, das nur für dieses eine `RUN` gilt.

```dockerfile
WORKDIR /app
```

#### `ENV <key>=<value>`

Setzt Umgebungsvariablen. Sie stehen in den folgenden Build-Schritten **und** im laufenden Container zur Verfügung. Zur Laufzeit lassen sie sich mit `docker run -e` überschreiben.

```dockerfile
ENV NODE_ENV=production
ENV PATH="/usr/local/bin:${PATH}"
```

#### `ARG <name>[=<default value>]`

Definiert eine Variable, die **nur während des Builds** existiert. Sie wird mit `docker build --build-arg NAME=value` gesetzt. Im laufenden Container steht sie nicht zur Verfügung, es sei denn, Sie übernehmen sie in ein `ENV`.

```dockerfile
ARG VERSION=latest
ARG VITE_API_URL=/api
ENV VITE_API_URL=${VITE_API_URL}
```

Übergeben Sie niemals Geheimnisse (Passwörter, Tokens) mit `ARG` oder `ENV`: Ihre Werte lassen sich aus dem Image auslesen, zum Beispiel mit `docker history`. Verwenden Sie stattdessen einen Secret-Mount, der nur während dieses einen `RUN` verfügbar ist:

```dockerfile
RUN --mount=type=secret,id=npmrc,target=/root/.npmrc npm ci
```

```bash
docker build --secret id=npmrc,src=$HOME/.npmrc -t my_image .
```

#### `EXPOSE <port>`

Dokumentiert, auf welchem Port die Anwendung lauscht. Der Port wird dadurch **nicht** veröffentlicht: Das erledigt `docker run -p`.

```dockerfile
EXPOSE 80
EXPOSE 80/tcp 443/tcp
```

#### `LABEL <key>=<value>`

Fügt dem Image Metadaten hinzu, die mit `docker image inspect` sichtbar sind. Verwenden Sie die standardisierten [OCI-Schlüssel](https://github.com/opencontainers/image-spec/blob/main/annotations.md). GitHub nutzt `org.opencontainers.image.source`, um ein Image in `ghcr.io` mit seinem Repository zu verknüpfen.

```dockerfile
LABEL org.opencontainers.image.title="my-app" \
      org.opencontainers.image.source="https://github.com/myuser/my-app"
```

#### `USER <username or UID>`

Legt den Benutzer fest, unter dem die folgenden `RUN`-Anweisungen sowie `CMD`/`ENTRYPOINT` des Containers ausgeführt werden. Container laufen standardmäßig als `root`; der Wechsel zu einem Benutzer ohne Privilegien ist daher ein mit wenig Aufwand erzielter Sicherheitsgewinn. Die `node`-Images enthalten bereits einen Benutzer `node`; bei anderen Images legen Sie einen mit `useradd` (bzw. `adduser` unter Alpine) an.

```dockerfile
RUN useradd --uid 10001 --no-create-home appuser
USER appuser
```

#### `CMD ["executable", "param1", "param2"]`

Der Standardbefehl des Containers. Nur das letzte `CMD` ist wirksam, und alles, was in `docker run IMAGE ...` nach dem Image-Namen folgt, ersetzt es.

```dockerfile
CMD ["node", "server.js"]
CMD ["nginx", "-g", "daemon off;"]
```

Verwenden Sie die JSON-Form („exec form“) `["executable", "arg"]`. Die Shell-Form `CMD node server.js` führt den Befehl über `/bin/sh -c` aus. Je nach Shell erhält Ihre Anwendung dann das Stoppsignal von `docker stop` nicht und wird nach 10 Sekunden zwangsweise beendet, statt sauber herunterzufahren.

#### `ENTRYPOINT ["executable", "param1"]`

Lässt den Container wie ein festes Programm arbeiten. `CMD` bzw. die Argumente nach dem Image-Namen in `docker run` werden als Parameter angehängt:

```dockerfile
ENTRYPOINT ["ping", "-c", "3"]
CMD ["localhost"]
```

```bash
docker run my_ping                # runs: ping -c 3 localhost
docker run my_ping example.com    # runs: ping -c 3 example.com
```

#### `HEALTHCHECK`

Teilt Docker mit, wie geprüft werden kann, ob der Container noch funktioniert. `docker ps` zeigt dann `(healthy)` oder `(unhealthy)` an, und Compose kann darauf warten (`depends_on: condition: service_healthy`).

Der Befehl läuft **innerhalb** des Containers, das Werkzeug muss dort also vorhanden sein. In `-slim`- und `-alpine`-Images ist `curl` *nicht* enthalten:

```dockerfile
# alpine images: busybox wget is available
HEALTHCHECK --interval=30s --timeout=3s CMD wget -q -O /dev/null http://127.0.0.1/ || exit 1
# python images: use Python itself
HEALTHCHECK --interval=30s --timeout=3s CMD ["python", "-c", "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/health')"]
```

#### `VOLUME ["/data"]`

Kennzeichnet ein Verzeichnis als Einhängepunkt. Starten Sie den Container ohne `-v` für diesen Pfad, legt Docker stillschweigend ein **anonymes** Volume an, das man leicht aus den Augen verliert. Meist ist es übersichtlicher, `VOLUME` wegzulassen und ein benanntes Volume explizit mit `docker run -v name:/data` einzubinden.

```dockerfile
VOLUME ["/data"]
```

#### `.dockerignore`

Listet Dateien auf, die beim Bauen **nicht** an Docker übertragen werden und daher nicht ins Image gelangen können. Legen Sie die Datei im Wurzelverzeichnis des Build-Kontexts ab und führen Sie darin Abhängigkeiten, Build-Ausgaben, lokale Konfiguration und Geheimnisse auf:

```text
node_modules/
dist/
.env
.git/
```

#### Beispiel für ein vollständiges Dockerfile

```dockerfile
FROM node:26-alpine

# Set working directory
WORKDIR /app

# Copy dependency files first: the install step below stays cached
# until package.json or package-lock.json change
COPY package.json package-lock.json ./

# Install exactly the versions from the lockfile, without devDependencies
RUN npm ci --omit=dev

# Copy application code (owned by the unprivileged "node" user)
COPY --chown=node:node . .

# Directory for persistent data - mount a volume here at runtime:
#   docker run -v app-data:/app/data ...
RUN mkdir -p /app/data && chown node:node /app/data

# Set environment variables
ENV NODE_ENV=production
ENV PORT=3000

# Expose port (documentation only - publish it with docker run -p)
EXPOSE 3000

# Don't run as root
USER node

# Check that the app answers (busybox wget is part of the alpine image)
HEALTHCHECK --interval=30s --timeout=3s CMD wget -q -O /dev/null http://127.0.0.1:3000/ || exit 1

# Start the application
CMD ["node", "server.js"]
```

Die Beispielanwendungen in [`examples/python`](examples/python) zeigen dieselben Ideen Schritt für Schritt: `1_base_image` → `2_multi_stage` → `3_production`.

### Container

#### `docker run [OPTIONS] IMAGE [COMMAND] [ARG...]`

Erzeugt und startet einen neuen Container aus einem Image. Ist das Image nicht auf Ihrem Rechner vorhanden, wird es zuerst heruntergeladen.

| Option | Bedeutung | Beispiel |
| --- | --- | --- |
| `-d` | Im Hintergrund ausführen (detached) | `docker run -d nginx` |
| `-p HOST:CONTAINER` | Einen Container-Port auf Ihrem Rechner veröffentlichen | `docker run -p 8080:80 nginx` |
| `--name` | Dem Container einen Namen geben | `docker run --name web nginx` |
| `-e KEY=value` | Eine Umgebungsvariable setzen | `docker run -e POSTGRES_PASSWORD=secret postgres` |
| `--env-file` | Umgebungsvariablen aus einer Datei lesen | `docker run --env-file .env my_image` |
| `-v VOLUME:PATH` | Ein benanntes Volume einbinden | `docker run -v app-data:/app/data my_image` |
| `-v ./DIR:PATH` | Ein Verzeichnis Ihres Rechners per Bind Mount einbinden | `docker run -v ./website:/usr/share/nginx/html nginx` |
| `--network` | Mit einem Netzwerk verbinden | `docker run --network my_network nginx` |
| `--rm` | Den Container nach dem Stoppen entfernen | `docker run --rm alpine echo "Hello World"` |
| `-it` | Interaktiv, mit Terminal | `docker run -it --rm ubuntu bash` |
| `--restart` | Neustart-Richtlinie: `no`, `on-failure`, `always`, `unless-stopped` | `docker run --restart unless-stopped nginx` |
| `--platform` | Ein Image für eine andere CPU-Architektur ausführen (langsamer, emuliert) | `docker run --platform linux/amd64 my_image` |
| `--memory`, `--cpus` | Arbeitsspeicher / CPU begrenzen | `docker run --memory 512m --cpus 0.5 nginx` |
| `--read-only` | Das Dateisystem des Containers schreibgeschützt machen (beschreibbar nur über Volumes) | `docker run --read-only -v app-data:/app/data my_image` |

Optionen stehen immer **vor** dem Image-Namen. Alles danach wird dem Container als Befehl übergeben.

**Vollständiges Beispiel:**

```bash
docker run -d --name web_server -p 8080:80 -v ./website:/usr/share/nginx/html --restart unless-stopped nginx
```

#### Container verwalten

```bash
docker ps                     # running containers
docker ps -a                  # all containers, including stopped ones
docker stop my_container      # stop gracefully (SIGTERM, after 10 s SIGKILL)
docker start my_container     # start a stopped container again
docker restart my_container
docker kill my_container      # stop immediately (SIGKILL)
docker rm my_container        # remove a stopped container
docker rm -f my_container     # stop and remove in one step
```

#### Einen Blick hineinwerfen

```bash
docker logs my_container                 # everything the app wrote to stdout/stderr
docker logs -f --tail 50 my_container    # last 50 lines, then follow new output
docker exec -it my_container sh          # open a shell (use bash if the image has it - alpine images don't)
docker exec my_container ls /app         # run a single command
docker cp my_container:/app/data/users.db .   # copy a file out of a container (works the other way, too)
docker inspect my_container              # all details as JSON
docker inspect -f '{{.State.Health.Status}}' my_container   # just one value
docker stats                             # live CPU and memory usage
```

### Images und Builds

#### `docker build [OPTIONS] PATH`

Baut ein Image aus einem Dockerfile. `PATH` ist der **Build-Kontext**: die Dateien, die `COPY` sehen kann.

```bash
docker build -t my_image:1.0 .                          # Dockerfile in the current directory
docker build -t my_image:1.0 -f other.Dockerfile .      # a different Dockerfile
docker build --build-arg VITE_API_URL=/api -t web .     # set an ARG
docker build --target test -t my_image:test .           # build only up to the stage "test"
docker build --no-cache -t my_image:1.0 .               # ignore the layer cache
docker build --progress=plain -t my_image:1.0 .         # show the full output of every step
docker buildx build --platform linux/amd64,linux/arm64 -t myuser/my_image:1.0 --push .   # multi-platform
```

#### Mit Images arbeiten

```bash
docker image ls                       # local images (short form: docker images)
docker pull nginx:stable-alpine       # download an image
docker image history my_image:1.0     # layers and their sizes: what makes the image big?
docker image inspect -f '{{.Architecture}}' my_image:1.0   # amd64 or arm64?
docker rmi my_image:1.0               # remove an image
```

#### `docker init`

Stellt einige Fragen und erzeugt ein `Dockerfile`, eine `.dockerignore` und eine `compose.yaml` für Ihr Projekt. Gut geeignet als Ausgangspunkt, den Sie anschließend lesen und anpassen.

### Image-Sicherheit

Images enthalten ein vollständiges Betriebssystem samt Bibliotheken, und darin werden ständig neue Schwachstellen (CVEs) entdeckt. Scannen Sie Ihre Images regelmäßig und bauen Sie sie neu, sobald das Basis-Image Korrekturen erhält.

```bash
docker scout quickview my_image:1.0                          # overview (needs a free Docker Hub login)
docker scout cves --only-severity critical,high my_image:1.0  # list the vulnerabilities

# Open-source alternative without an account: Trivy, run as a container
docker save my_image:1.0 -o image.tar
docker run --rm -v "$PWD":/scan -v trivy-cache:/root/.cache aquasec/trivy:0.77.0 \
  image --input /scan/image.tar --scanners vuln --severity HIGH,CRITICAL --ignore-unfixed
# images in a registry can be scanned directly, without docker save
docker run --rm -v trivy-cache:/root/.cache aquasec/trivy:0.77.0 image --scanners vuln python:3.15-slim
```

`--ignore-unfixed` blendet Probleme aus, für die es noch keine Korrektur gibt, da Sie dagegen derzeit nichts unternehmen können. Typische Maßnahmen:

- Ein neueres oder kleineres Basis-Image verwenden (`-slim`, `-alpine`, distroless): Was nicht im Image enthalten ist, kann auch nicht verwundbar sein.
- Die eigenen Abhängigkeiten aktualisieren (das Lockfile).
- Werkzeuge, die nur zum Bauen benötigt werden, aus dem finalen Image entfernen, zum Beispiel mit einem Multi-Stage-Build.

### Registries

Ein Image-Name hat die Form `[REGISTRY/]NAMESPACE/NAME[:TAG]`. Ohne Angabe einer Registry wird Docker Hub verwendet, ohne Tag `latest`.

```bash
docker login                                     # Docker Hub
docker login ghcr.io -u myuser                   # GitHub Container Registry, password: a personal access token

docker tag my_image:1.0 myuser/my_image:1.0              # name for Docker Hub
docker tag my_image:1.0 ghcr.io/myuser/my_image:1.0      # name for GHCR (lowercase!)
docker push ghcr.io/myuser/my_image:1.0

docker buildx imagetools inspect ghcr.io/myuser/my_image:1.0   # digest and platforms of an image in the registry
docker pull ghcr.io/myuser/my_image@sha256:...                 # pull exactly one version, by digest
```

### Netzwerke

Container im selben **benutzerdefinierten** Netzwerk erreichen sich gegenseitig über den Containernamen (z. B. `http://backend:8000`). Im Standardnetzwerk `bridge` funktioniert das nicht.

```bash
docker network create my_network
docker run -d --name backend --network my_network my_backend
docker network ls
docker network inspect my_network               # which containers are connected?
docker network connect my_network my_container  # add a running container
docker network disconnect my_network my_container
docker network rm my_network
```

`localhost` bezeichnet innerhalb eines Containers **diesen Container selbst**, weder Ihren Rechner noch andere Container.

### Volumes

```bash
docker volume create app-data
docker volume ls
docker volume inspect app-data      # where is the data stored?
docker volume rm app-data           # deletes the data!
```

| | Benanntes Volume | Bind Mount |
| --- | --- | --- |
| Syntax | `-v app-data:/app/data` | `-v ./data:/app/data` |
| Verwaltet von | Docker | Ihnen (ein normales Verzeichnis) |
| Geeignet für | Datenbanken und andere Daten in der Produktion | Entwicklung: Code bearbeiten oder Dateien von Ihrem Rechner aus ansehen |
| Anfangsinhalt | Wird aus dem Image kopiert, wenn das Volume neu und leer ist | Ihr Verzeichnis verdeckt, was das Image an diesem Pfad enthielt |

Beide überstehen `docker rm`. Nur `docker volume rm` (oder `docker compose down -v`) löscht ein benanntes Volume.

### Docker Compose

Compose beschreibt mehrere Container in einer Datei (`compose.yaml` oder `docker-compose.yml`). Es legt ein Netzwerk für das Projekt an, sodass sich die Dienste gegenseitig über den **Dienstnamen** erreichen.

```yaml
services:
  backend:
    build: ./backend                 # build from ./backend/Dockerfile
    image: myuser/backend:1.0        # name of the built image
    environment:
      DB_PATH: /app/data/users.db
    volumes:
      - backend-data:/app/data       # named volume, declared below
    healthcheck:                     # optional if the Dockerfile has a HEALTHCHECK
      test: ["CMD", "python", "-c", "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/health')"]
      interval: 10s

  frontend:
    build: ./frontend
    ports:
      - "8080:80"                    # HOST:CONTAINER
    depends_on:
      backend:
        condition: service_healthy   # wait until the backend is healthy, not just started

volumes:
  backend-data:
```

Ein vollständiges, lauffähiges Beispiel finden Sie in [`examples/docker-compose.yml`](examples/docker-compose.yml).

```bash
docker compose up -d                # create and start everything in the background
docker compose up -d --build        # rebuild images first (needed after code changes!)
docker compose ps                   # status of the services
docker compose logs -f backend      # follow the logs of one service
docker compose exec backend sh      # shell in a running service
docker compose stop                 # stop the containers, but keep them
docker compose down                 # stop and remove containers and the network (volumes stay)
docker compose down -v              # ... and remove the named volumes (deletes your data!)
docker compose build                # only build the images
docker compose push                 # push the images to the names given under "image:"
docker compose config               # show the final config after ${VARIABLES} are filled in
```

Compose liest Variablen wie `${TAG:-latest}` aus Ihrer Shell oder aus einer `.env`-Datei neben der Compose-Datei. Mit `-f` wählen Sie eine andere Datei: `docker compose -f compose.dev.yaml up`.

#### Ressourcenlimits und Logging

```yaml
services:
  backend:
    deploy:
      resources:
        limits:
          cpus: "1.0"            # at most one CPU core
          memory: 256M           # the container is killed (OOM) if it needs more
    logging:
      driver: json-file
      options:
        max-size: "10m"          # rotate the log file at 10 MB ...
        max-file: "3"            # ... and keep at most 3 files
```

Ohne diese Limits kann ein einzelner Container den gesamten Arbeitsspeicher des Rechners belegen, und seine Logs wachsen, bis die Festplatte voll ist. Prüfen Sie die Limits mit `docker stats`.

#### Secrets

Schreiben Sie Passwörter weder in die Compose-Datei noch in `environment:`, wo sie in `docker inspect` sichtbar werden. Compose bindet Secrets als Dateien unter `/run/secrets/<name>` ein. Viele offizielle Images können ihr Passwort aus einer solchen Datei lesen (Variablen mit der Endung `_FILE`):

```yaml
services:
  db:
    image: postgres:19-alpine
    environment:
      POSTGRES_PASSWORD_FILE: /run/secrets/db_password
    secrets:
      - db_password

secrets:
  db_password:
    file: ./db_password.txt      # keep this file out of Git!
```

#### Entwicklung mit `watch`

`docker compose watch` startet die Dienste und kopiert anschließend geänderte Dateien in die laufenden Container (`sync`) oder baut das Image neu (`rebuild`). Sie bearbeiten den Code auf Ihrem Rechner, und die Anwendung im Container lädt neu.

```yaml
services:
  backend:
    build: ./backend
    command: ["uvicorn", "main:app", "--host", "0.0.0.0", "--reload"]
    develop:
      watch:
        - action: sync           # copy changes into the container
          path: ./backend/main.py
          target: /app/main.py
        - action: rebuild        # rebuild the image when dependencies change
          path: ./backend/requirements.txt
```

```bash
docker compose -f compose.dev.yaml watch
```

Ein lauffähiges Setup für die Beispielanwendung finden Sie in [`examples/compose.dev.yaml`](examples/compose.dev.yaml).

### Aufräumen

```bash
docker system df                    # how much space do images, containers, volumes and cache use?
docker container prune              # remove all stopped containers
docker image prune                  # remove dangling (untagged) images
docker image prune -a               # remove all images not used by any container
docker volume prune                 # remove unused anonymous volumes (add -a for named ones, too: deletes data!)
docker builder prune                # remove the build cache
docker system prune                 # stopped containers, unused networks, dangling images, build cache
docker system prune -a --volumes    # everything unused, including images and volumes (deletes data!)
```

### Fehlerbehebung

| Problem | Wahrscheinliche Ursache und Lösung |
| --- | --- |
| `Cannot connect to the Docker daemon` | Docker Desktop bzw. der Docker-Dienst läuft nicht. Starten Sie ihn und prüfen Sie mit `docker version`. |
| `port is already allocated` / `address already in use` | Ein anderer Container oder ein anderes Programm belegt den Host-Port. Finden Sie ihn mit `docker ps` oder wählen Sie einen anderen Host-Port: `-p 8081:80`. |
| Container stoppt direkt nach `docker run` | Der Hauptprozess wurde beendet oder ist abgestürzt. Sehen Sie sich `docker logs my_container` an. |
| `Conflict. The container name "/web" is already in use` | Ein Container mit diesem Namen existiert noch, eventuell gestoppt. `docker rm -f web`. |
| Codeänderungen werden nicht sichtbar | Das Image wird nicht automatisch neu gebaut. `docker build ...` und einen neuen Container starten oder `docker compose up -d --build`. |
| Container erreichen sich nicht über ihren Namen | Sie befinden sich nicht im selben benutzerdefinierten Netzwerk. Verwenden Sie `--network` oder Compose. Verwenden Sie zwischen Containern nicht `localhost`. |
| Anwendung im Container ist im Browser nicht erreichbar | Port nicht veröffentlicht (`-p`), oder die Anwendung lauscht im Container nur auf `127.0.0.1`. Sie muss auf `0.0.0.0` lauschen. |
| `exec format error` / `no matching manifest for linux/amd64` | Das Image wurde für eine andere CPU-Architektur gebaut (z. B. auf einem Mac mit Apple Silicon). Bauen Sie mit `--platform linux/amd64,linux/arm64`. |
| `permission denied` beim Schreiben in ein Volume | Der Container läuft als Nicht-Root-Benutzer, dem das Verzeichnis nicht gehört. Legen Sie es im Dockerfile mit `chown` an, oder korrigieren Sie bei Bind Mounts den Eigentümer des Verzeichnisses. |
| `exec: "bash": executable file not found` | Das Image enthält keine bash (z. B. alpine). Verwenden Sie `sh`. |
| Container startet immer wieder neu, `docker inspect` zeigt `OOMKilled: true` | Er benötigte mehr Arbeitsspeicher als sein Limit. Erhöhen Sie `--memory` / `limits.memory` oder finden Sie heraus, warum die Anwendung so viel verbraucht. |
| Festplatte ist voll | `docker system df`, danach die Befehle unter [Aufräumen](#aufräumen). |
