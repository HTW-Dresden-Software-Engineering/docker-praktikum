# Vorlage: Single-Page-App (Vue.js, React, Svelte, Angular)

## Ansatz

Eine Single-Page-App besteht nach dem Build nur aus statischen Dateien. Ein **Multi-Stage-Build** kompiliert sie mit Node.js und liefert das Ergebnis mit **nginx** aus. Node.js und `node_modules` gelangen nicht in das finale Image. nginx leitet zusätzlich Anfragen an `/api/` an das Backend weiter, sodass Browser und API dieselbe Adresse verwenden und keine CORS-Konfiguration nötig ist.

Das Frontend der Beispielanwendung ([`examples/vuejs`](../../examples/vuejs)) folgt diesem Ansatz.

## Anpassen

- **Build-Ausgabe:** Vite schreibt nach `dist/`. Angular schreibt nach `dist/<projektname>/browser`; passen Sie das `COPY --from=build` entsprechend an.
- **Backend-Adresse:** `BACKEND_URL` auf den Dienstnamen und Port Ihres Backends in der `compose.yaml` setzen. Sie lässt sich zur Laufzeit mit `-e BACKEND_URL=...` überschreiben.
- **API-Präfix:** Wenn Ihr Backend selbst unter `/api/...` antwortet, entfernen Sie die `rewrite`-Zeile im Template.
- **Kein Backend:** Den `location /api/`-Block und `BACKEND_URL` einfach entfernen.

## Build-Zeit vs. Laufzeit

Alle `VITE_*`-Variablen werden beim Build **fest in das JavaScript geschrieben** und lassen sich später nicht mit `-e` ändern. Legen Sie dort deshalb nur Werte ab, die in jeder Umgebung gleich sind (z. B. den relativen Pfad `/api`). Adressen, die sich zwischen Umgebungen unterscheiden, gehören in die nginx-Konfiguration (`BACKEND_URL`). Siehe [Aufgabe 2](../../tasks/2/README.md), Schritt 5.

## Stolpersteine

- Ohne `try_files ... /index.html` liefert nginx beim Neuladen einer Unterseite (z. B. `/users/3`) einen 404-Fehler, weil diese Datei nicht existiert.
- Eine lokale `.env` mit `VITE_API_URL=http://localhost:8000` würde beim Build gelesen und das Image an Ihren Rechner binden; sie ist deshalb in der `.dockerignore` ausgeschlossen.
- **pnpm oder yarn:** siehe Hinweis in der [Express-Vorlage](../node-express/README.md#stolpersteine).
- **Nicht-Root:** Das Image `nginx/nginx-unprivileged` läuft ohne Root-Rechte und lauscht auf Port 8080, siehe Zusatzaufgabe in [Aufgabe 4](../../tasks/4/README.md).
- Für die Entwicklung mit Hot Reload (Vite-Dev-Server) siehe [Aufgabe 7](../../tasks/7/README.md).
