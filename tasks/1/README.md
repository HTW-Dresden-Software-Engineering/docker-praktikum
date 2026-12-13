# Aufgabe 1: Docker kennenlernen

## Lernziele

Nach dieser Aufgabe können Sie

- den Unterschied zwischen einem **Image** und einem **Container** erklären
- Container starten, auflisten, stoppen und entfernen
- einen Port innerhalb eines Containers von Ihrem Rechner aus erreichbar machen

## Vorbereitung

Installieren Sie [Docker Desktop](https://docs.docker.com/get-docker/) (bzw. Docker Engine unter Linux) und prüfen Sie, ob die Installation funktioniert:

```bash
docker version
docker run --rm hello-world
```

## Arbeitsschritte

1. Bearbeiten Sie die ersten beiden Teile des Docker-Lernpfads [Get started with Docker containers](https://docs.docker.com/learn/paths/get-started-with-docker-containers/):
   - *What is a container?*
   - *Run your first container*

   Hören Sie vor *Keep data with volumes and bind mounts* auf. Volumes und Compose folgen in [Aufgabe 5](../5/README.md).

2. Probieren Sie es selbst mit einem nginx-Webserver aus:

   ```bash
   docker run -d --name web -p 8080:80 nginx:stable-alpine
   ```

   - Öffnen Sie <http://localhost:8080>.
   - Suchen Sie den Container mit `docker ps` und sehen Sie sich seine Ausgabe mit `docker logs web` an.
   - Öffnen Sie mit `docker exec -it web sh` eine Shell im laufenden Container. Sehen Sie sich dort folgende Dateipfade an: `ls /usr/share/nginx/html`, `cat /etc/os-release` und verlassen Sie die Shell mit `exit`.
   - Starten Sie einen **zweiten** Container aus demselben Image auf Port 8081. Ändern Sie in einem der beiden die Startseite, zum Beispiel: `docker exec web sh -c 'echo Hello > /usr/share/nginx/html/index.html'`. Ist der andere Container davon betroffen?
   - Stoppen und entfernen Sie beide Container. Führen Sie anschließend `docker ps -a` und `docker images` aus. Was ist verschwunden, und was ist noch vorhanden?

## Abgeschlossen wenn

- [ ] `docker run --rm hello-world` funktioniert auf Ihrem Rechner.
- [ ] Sie können die folgenden Fragen beantworten.

## Fragen

1. Was ist der Unterschied zwischen einem Image und einem Container? Wie viele Container lassen sich aus einem Image starten?
2. Welche Zahl in `-p 8080:80` ist der Port auf Ihrem Rechner, und welche der Port innerhalb des Containers?
3. Ihre Änderung an `index.html` war nach dem Entfernen des Containers verloren. Warum? Wo müssten Sie Daten speichern, damit sie erhalten bleiben?
