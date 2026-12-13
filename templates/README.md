# Vorlagen für Dockerfiles und Hilfsdienste

Dieses Verzeichnis enthält **Ausgangspunkte** für häufig verwendete Frameworks und für typische Hilfsdienste (Sidecar-Services) wie Datenbanken. Die Vorlagen zeigen jeweils einen bewährten Ansatz. Sie sind **keine fertige Lösung**: Ihr Projekt hat eigene Verzeichnisse, Ports, Einstiegspunkte und Abhängigkeiten.

> Schreiben Sie Ihr eigenes Dockerfile. Nutzen Sie die Vorlagen, um den Ansatz für Ihr Framework zu verstehen, und übernehmen Sie nur Zeilen, die Sie erklären können. Stellen, die Sie in jedem Fall anpassen müssen, sind mit `TODO` markiert.

## Frameworks

| Framework | Vorlage | Ansatz |
| --- | --- | --- |
| FastAPI | [`python-fastapi`](python-fastapi) | Python-Image, uvicorn als Server |
| Flask | [`python-flask`](python-flask) | Python-Image, gunicorn als Server |
| Django | [`python-django`](python-django) | Python-Image, gunicorn, `collectstatic` beim Build, Migrationen beim Start |
| Express / Node.js-Backend | [`node-express`](node-express) | Node-Image, nur Produktionsabhängigkeiten |
| Vue.js, React, Svelte, Angular (SPA) | [`vite-spa`](vite-spa) | Multi-Stage: mit Node bauen, statische Dateien mit nginx ausliefern |
| Nuxt | [`nuxt`](nuxt) | Multi-Stage: mit Node bauen, nur `.output` ausliefern |
| Next.js | [`nextjs`](nextjs) | Multi-Stage mit `output: "standalone"` |
| Spring Boot | [`java-spring-boot`](java-spring-boot) | Multi-Stage: mit JDK und Maven bauen, mit JRE ausführen |

Jedes Verzeichnis enthält ein `Dockerfile`, eine `.dockerignore` und eine README.md mit Hinweisen zum Anpassen und zu typischen Stolpersteinen. Kopieren Sie `Dockerfile` und `.dockerignore` in das Wurzelverzeichnis Ihrer Anwendung (bzw. des jeweiligen Teilprojekts, z. B. `frontend/` und `backend/`).

Ihr Framework fehlt? Der Ansatz ist fast immer derselbe; orientieren Sie sich an der Vorlage, die Ihrer Sprache am nächsten kommt.

## Hilfsdienste für Compose

Das Verzeichnis [`compose`](compose) enthält Ausschnitte für `compose.yaml`, die Sie in Ihre eigene Compose-Datei übernehmen:

| Dienst | Vorlage |
| --- | --- |
| PostgreSQL | [`compose/postgres.yaml`](compose/postgres.yaml) |
| MariaDB / MySQL | [`compose/mariadb.yaml`](compose/mariadb.yaml) |
| MongoDB | [`compose/mongodb.yaml`](compose/mongodb.yaml) |
| Redis (Cache, Queue) | [`compose/redis.yaml`](compose/redis.yaml) |

Jeder Ausschnitt enthält einen Healthcheck (damit Ihre Anwendung mit `condition: service_healthy` warten kann), ein benanntes Volume für die Daten und, wo nötig, ein Secret für das Passwort.

## Der gemeinsame Ansatz

Alle Vorlagen folgen denselben Regeln, die in den [Aufgaben](../tasks) Schritt für Schritt erarbeitet werden:

1. **Konkretes Basis-Image** mit Versionsnummer statt `latest`, möglichst eine kleine Variante (`-slim`, `-alpine`). → [Aufgabe 3](../tasks/3/README.md)
2. **Erst die Abhängigkeiten, dann der Code:** Lockfile kopieren, Abhängigkeiten installieren, danach den Quellcode kopieren. So bleibt die Installation im Layer-Cache. → [Aufgabe 3](../tasks/3/README.md)
3. **`.dockerignore`:** Abhängigkeiten, Build-Ausgaben, `.git` und `.env` gehören nicht in den Build-Kontext. → [Aufgabe 3](../tasks/3/README.md)
4. **Multi-Stage**, wenn ein Build-Schritt nötig ist: Compiler, SDKs und Entwicklungsabhängigkeiten bleiben in der Build-Stage. → [Aufgabe 4](../tasks/4/README.md)
5. **Kein Root:** Der Container läuft als Benutzer ohne Privilegien. → [Aufgabe 4](../tasks/4/README.md)
6. **Healthcheck** mit einem Werkzeug, das im Image tatsächlich vorhanden ist. → [Aufgabe 4](../tasks/4/README.md)
7. **Konfiguration zur Laufzeit:** Datenbank-URL, Passwörter und Ähnliches kommen über Umgebungsvariablen bzw. Secrets, nicht ins Image. → [Aufgabe 2](../tasks/2/README.md), [Aufgabe 5](../tasks/5/README.md)
8. **Auf `0.0.0.0` lauschen:** Ein Server, der im Container nur auf `127.0.0.1` lauscht, ist von außen nicht erreichbar.
9. **`CMD` in JSON-Form**, damit `docker stop` die Anwendung sauber beendet.

Prüfen Sie Ihr Ergebnis mit den Checklisten unter „Ihr eigenes Projekt“ in den Aufgaben [3](../tasks/3/README.md), [4](../tasks/4/README.md) und [5](../tasks/5/README.md).
