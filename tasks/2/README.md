# Aufgabe 2: Beispiele mit der Docker CLI `docker` allein ausführen

## Lernziele

Nach dieser Aufgabe können Sie

- Images aus vorhandenen Dockerfiles bauen und ausführen
- Container mit `docker logs` und `docker exec` untersuchen und Fehler finden
- erklären, warum Container ein **benutzerdefiniertes Netzwerk** benötigen, um sich gegenseitig über ihren Namen zu finden
- Konfiguration zur **Build-Zeit** von Konfiguration zur **Laufzeit** unterscheiden

Lesen Sie zuerst die [README der Beispiele](../../examples/README.md). Dort wird die Architektur der Anwendung erklärt.

> Verwenden Sie in dieser Aufgabe **kein** `docker compose`. Ziel ist es, zu sehen, was Compose Ihnen später abnimmt.

## Arbeitsschritte

### 1. Ohne Docker

Starten Sie Backend und Frontend direkt auf Ihrem Rechner, wie in der README der Beispiele unter *Development without Docker* beschrieben. Legen Sie über die Weboberfläche einige Benutzer an, bearbeiten Sie diese, und sehen Sie sich die API unter <http://localhost:8000/docs> an. Beenden Sie anschließend beide Anwendungen wieder, damit die Ports frei werden.

### 2. Das Backend im Container

```bash
cd examples
docker build -t backend-example -f python/1_base_image.Dockerfile python
docker run -d --name backend -p 8000:8000 backend-example
```

- Öffnen Sie <http://localhost:8000/docs> und legen Sie einen Benutzer an.
- `docker logs backend`: Woher stammen diese Zeilen?
- `docker exec -it backend sh`: Suchen Sie die Datenbankdatei (`ls -l /app/data`).
- Entfernen Sie den Container (`docker rm -f backend`) und starten Sie mit demselben `docker run`-Befehl einen neuen. Ist Ihr Benutzer noch vorhanden? (Merken Sie sich die Antwort für Aufgabe 5.)

### 3. Das Frontend im Container

```bash
docker build -t frontend-example -f vuejs/1_base_image.Dockerfile vuejs
docker run -d --name frontend -p 8080:80 frontend-example
```

Öffnen Sie <http://localhost:8080> und klicken Sie auf „Get Users“. Die Seite lädt, das Laden der Benutzer schlägt jedoch mit einer Fehlermeldung fehl. In den Entwicklerwerkzeugen des Browsers (Tab „Netzwerk“) sehen Sie, dass die Aufrufe von `/api/users` mit **502 Bad Gateway** fehlschlagen.

Finden Sie die Ursache. Lesen Sie `vuejs/nginx.conf.template`: Wohin leitet nginx Anfragen an `/api/` weiter? Lässt sich der Name `backend` innerhalb des Frontend-Containers auflösen? (Probieren Sie `docker exec frontend nslookup backend`.)

### 4. Die Container verbinden

```bash
docker rm -f frontend backend
docker network create user-app
docker run -d --name backend  --network user-app -p 8000:8000 backend-example
docker run -d --name frontend --network user-app -p 8080:80   frontend-example
```

Die Anwendung sollte nun vollständig funktionieren. Führen Sie `docker network inspect user-app` aus und finden Sie beide Container in der Ausgabe.

### 5. Zwei Arten von Konfiguration

Das Frontend-Image hat zwei Konfigurationsmöglichkeiten (siehe die Tabelle in der README der Beispiele):

- Starten Sie einen Frontend-Container mit einer anderen Backend-Adresse, *ohne neu zu bauen*: `docker run ... -e BACKEND_URL=http://does-not-exist:8000 ...`. Was passiert? Prüfen Sie das Ergebnis mit `docker exec <container> cat /etc/nginx/conf.d/default.conf`.
- Warum lässt sich `VITE_API_URL` **nicht** mit `-e` ändern? Sehen Sie sich an, wo die Variable in `vuejs/1_base_image.Dockerfile` verwendet wird.

### 6. Etwas verändern

- Machen Sie das Backend auf Port **9000 Ihres Rechners** erreichbar, ohne eine Datei zu ändern.
- Lassen Sie nun die Anwendung *innerhalb* des Containers auf Port 5000 statt 8000 lauschen. Welche Zeilen im Dockerfile müssen Sie ändern, und funktioniert das Frontend danach noch? Was müssen Sie zusätzlich anpassen?
- Ergänzen Sie eine der Anwendungen um eine kleine Funktion (z. B. einen neuen Endpunkt `GET /users/count`). Bauen Sie das Image neu, ersetzen Sie den laufenden Container und testen Sie die Änderung.

## Abgeschlossen wenn

- [ ] Die vollständige Anwendung läuft in zwei Containern, die mit `docker run` gestartet und über Ihr eigenes Netzwerk verbunden sind.
- [ ] Sie können den 502-Fehler aus Schritt 3 erklären.
- [ ] Ihre Änderung aus Schritt 6 funktioniert im Container.

## Fragen

1. Was ist der Unterschied zwischen `-p 9000:8000` und einer Änderung des Ports in `CMD`/`EXPOSE`?
2. Warum konnte das Frontend das Backend im Standardnetzwerk nicht finden, im Netzwerk `user-app` dagegen schon?
3. Nennen Sie je ein Beispiel für eine Einstellung, die ins Image gehört (Build-Zeit), und eine, die zu `docker run` gehört (Laufzeit). Warum ist dieser Unterschied wichtig, wenn dasselbe Image in der Test- und in der Produktionsumgebung laufen soll?
