# Aufgabe 6: Arbeiten mit Registries

## Lernziele

Nach dieser Aufgabe können Sie

- aussagekräftige Tags wählen und den Unterschied zwischen einem **Tag** und einem **Digest** erklären
- Images in die **GitHub Container Registry (GHCR)** hochladen und auf einem anderen Rechner herunterladen
- Images bauen, die sowohl auf **amd64**- als auch auf **arm64**-Rechnern laufen

Hintergrundlektüre: [Working with the Container registry](https://docs.github.com/en/packages/working-with-a-github-packages-registry/working-with-the-container-registry) (GitHub-Dokumentation).

> Im Praktikum laden Sie Ihre Images in die **GitHub Container Registry (GHCR)** unter `ghcr.io` hoch. Sie benötigen dafür nur Ihr GitHub-Konto, und die Images werden mit Ihrem Repository verknüpft.

## Arbeitsschritte

### 1. Bei GHCR anmelden

Image-Namen auf GHCR haben die Form `ghcr.io/<github-user>/<image>:<tag>` und müssen vollständig **kleingeschrieben** sein, auch wenn Ihr GitHub-Benutzername Großbuchstaben enthält.

1. Erstellen Sie auf GitHub einen [Personal Access Token (classic)](https://github.com/settings/tokens/new) mit dem Scope `write:packages` (schließt `read:packages` ein). Wählen Sie ein Ablaufdatum, das bis zum Ende des Semesters reicht. Fine-grained Tokens werden von GHCR nicht unterstützt.
2. Melden Sie sich an. Geben Sie als Passwort den Token ein, nicht Ihr GitHub-Passwort:

   ```bash
   docker login ghcr.io -u <github-user>
   ```

   Docker speichert die Anmeldung, Sie müssen das also nur einmal pro Rechner tun. Behandeln Sie den Token wie ein Passwort: Er gehört weder in Ihr Repository noch in ein Dockerfile oder eine Compose-Datei.

3. Neue Pakete auf GHCR sind **privat**. Damit andere Ihr Image ohne Anmeldung herunterladen können, öffnen Sie nach dem ersten Upload das Paket auf GitHub (Profil → *Packages*) → *Package settings* → *Change visibility* → *Public*.

> Docker Hub funktioniert nach demselben Prinzip (Image-Namen `<docker-hub-user>/<image>:<tag>`, Anmeldung mit `docker login`). Im Praktikum verwenden Sie jedoch GHCR.

### 2. Die Beispielanwendung mit Compose hochladen

Die Image-Namen in `examples/docker-compose.yml` verwenden die Variablen `IMAGE_PREFIX` und `TAG`:

```bash
cd examples
export IMAGE_PREFIX=ghcr.io/<github-user>     # lowercase!
export TAG=1.0
docker compose build
docker compose push
```

Prüfen Sie auf GitHub unter Ihrem Profil → *Packages*, dass beide Images angekommen sind, und stellen Sie die Sichtbarkeit auf *Public* (siehe Schritt 1).

Öffnen Sie die Seite eines Pakets: Dank des Labels `org.opencontainers.image.source` (Aufgabe 4) ist es mit Ihrem Repository verknüpft. Falls nicht, prüfen Sie, ob das Label auf Ihren Fork verweist, und bauen Sie neu.

### 3. Tags und Digests

1. Laden Sie dasselbe Image unter einem zweiten Tag, `latest`, erneut hoch: `docker tag $IMAGE_PREFIX/fastapi-example:1.0 $IMAGE_PREFIX/fastapi-example:latest`, danach `push`.
2. Führen Sie `docker buildx imagetools inspect $IMAGE_PREFIX/fastapi-example:1.0` und dasselbe für `:latest` aus. Vergleichen Sie die Digests (`sha256:...`).
3. Ändern Sie etwas im Backend, bauen Sie es und laden Sie es als `1.1` und **zusätzlich** als `latest` hoch. Auf welchen Digest verweist `latest` jetzt?
4. Laden Sie die alte Version über ihren Digest herunter: `docker pull $IMAGE_PREFIX/fastapi-example@sha256:<digest of 1.0>`.

### 4. Auf einem anderen Rechner ausführen

Bitten Sie eine Kommilitonin oder einen Kommilitonen, Ihre Images herunterzuladen und auszuführen. Geben Sie dabei nur die Image-Namen weiter, nicht Ihren Code.

- Funktioniert es? Erhält Ihr Gegenüber den Fehler `no matching manifest for linux/amd64` oder `exec format error`, haben Sie vermutlich auf einem Mac mit Apple Silicon (**arm64**) gebaut, während der andere Rechner Intel/AMD (**amd64**) verwendet, oder umgekehrt. Prüfen Sie dies mit `docker image inspect <image> --format '{{.Architecture}}'`.
- Bauen Sie für beide Plattformen und laden Sie erneut hoch:

  ```bash
  docker buildx build --platform linux/amd64,linux/arm64 \
    -t $IMAGE_PREFIX/fastapi-example:1.1 -f python/3_production.Dockerfile --push python
  ```

  Meldet Docker, dass Multi-Plattform-Builds mit dem `docker`-Treiber nicht unterstützt werden, legen Sie zuerst mit `docker buildx create --use` einen Builder an oder aktivieren Sie in Docker Desktop den *containerd image store*.

  Führen Sie erneut `docker buildx imagetools inspect` aus. Was hat sich geändert?

### 5. Ihr eigenes Projekt

Laden Sie die Images Ihres eigenen Projekts nach GHCR hoch. Tragen Sie dazu die Image-Namen in Ihrer `compose.yaml` ein, dann genügen `docker compose build` und `docker compose push`:

```yaml
services:
  app:
    build: .
    image: ghcr.io/<github-user>/<project>-app:${TAG:-latest}
```

Ergänzen Sie in jedem Dockerfile **OCI-Labels** (siehe [Aufgabe 4](../4/README.md), Schritt 6). GHCR wertet drei davon aus:

| Label | Wirkung auf GHCR |
| --- | --- |
| `org.opencontainers.image.source` | Verknüpft das Paket mit Ihrem Repository. Das Paket erscheint dort unter *Packages* und übernimmt die Zugriffsrechte des Repositorys. |
| `org.opencontainers.image.description` | Kurzbeschreibung auf der Paketseite (max. 512 Zeichen) |
| `org.opencontainers.image.licenses` | Lizenz auf der Paketseite, als SPDX-Kennung (z. B. `MIT`) |

```dockerfile
LABEL org.opencontainers.image.title="<project>-app" \
      org.opencontainers.image.source="https://github.com/<github-user>/<repository>" \
      org.opencontainers.image.description="Backend of my project" \
      org.opencontainers.image.licenses="MIT"
```

Prüfen Sie die Labels vor dem Hochladen mit `docker image inspect <image> --format '{{json .Config.Labels}}'`. Bei Multi-Plattform-Images (Schritt 4) zeigt GHCR die Beschreibung nur an, wenn sie zusätzlich als Annotation am Image-Index hängt: `docker buildx build --annotation "index:org.opencontainers.image.description=..." ...`.


- [ ] Die Images Ihres Projekts liegen auf GHCR (`ghcr.io/<github-user>/...`) mit einem aussagekräftigen Versions-Tag (nicht nur `latest`).
- [ ] Die Pakete sind öffentlich, mit Ihrem Repository verknüpft und haben eine Beschreibung (OCI-Labels `source`, `description`, `licenses`).
- [ ] Sie sind für `linux/amd64` und `linux/arm64` verfügbar.
- [ ] Eine andere Person hat sie erfolgreich auf ihrem Rechner ausgeführt, und zwar nur mit `docker pull` / `docker compose` und den Image-Namen.

### 6. Zusatzaufgabe: Automatisieren

Schreiben Sie einen GitHub-Actions-Workflow, der Ihre Images baut und nach GHCR hochlädt, sobald Sie einen Git-Tag wie `v1.2.0` pushen. Sehen Sie sich dazu die Actions `docker/login-action`, `docker/setup-buildx-action`, `docker/metadata-action` und `docker/build-push-action` an. Innerhalb eines Workflows können Sie sich mit dem eingebauten `GITHUB_TOKEN` bei GHCR anmelden und benötigen daher keinen Personal Access Token.

## Abgeschlossen wenn

- [ ] Ihre Images liegen öffentlich auf GHCR und können von einer anderen Person heruntergeladen und auf deren Rechner ausgeführt werden.
- [ ] Sie können die Ergebnisse des Tag/Digest-Experiments aus Schritt 3 erklären.

## Fragen

1. Warum ist es riskant, `myapp:latest` in Produktion zu betreiben? Was sollten Sie stattdessen verwenden?
2. Was ist der Unterschied zwischen einem Tag und einem Digest? Welcher von beiden kann sich ändern?
3. Warum läuft ein Image, das auf einem Mac mit Apple Silicon gebaut wurde, nicht zwangsläufig auf dem Windows-Laptop einer Kommilitonin oder eines Kommilitonen?
