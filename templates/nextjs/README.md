# Vorlage: Next.js

## Ansatz

Mit der Einstellung `output: "standalone"` erzeugt `next build` in `.next/standalone` einen minimalen Server, der nur die tatsächlich benötigten Abhängigkeiten enthält. Ein **Multi-Stage-Build** baut die Anwendung und übernimmt in das finale Image nur diesen Server sowie die statischen Dateien. Das Image wird dadurch ein Vielfaches kleiner als mit dem vollständigen `node_modules`.

## Anpassen

- In `next.config.ts` (bzw. `.js`/`.mjs`) ergänzen:

  ```ts
  const nextConfig = { output: "standalone" };
  export default nextConfig;
  ```

- Eine Route für den Healthcheck ergänzen, z. B. `app/api/health/route.ts` mit `export function GET() { return new Response("ok"); }`.
- Hat Ihr Projekt kein Verzeichnis `public/`, entfernen Sie die entsprechende `COPY`-Zeile, sonst schlägt der Build fehl.

## Build-Zeit vs. Laufzeit

- `NEXT_PUBLIC_*`-Variablen werden beim Build in das JavaScript für den Browser geschrieben. Sie lassen sich später **nicht** mit `-e` ändern.
- Alle anderen Umgebungsvariablen stehen nur auf dem Server zur Verfügung (Server Components, Route Handlers) und werden zur Laufzeit gelesen. Dorthin gehören Backend-Adressen im Compose-Netzwerk (z. B. `http://backend:8000`) und Zugangsdaten.

## Stolpersteine

- Ohne `HOSTNAME=0.0.0.0` lauscht der Server nur innerhalb des Containers und ist von außen nicht erreichbar.
- Wenn der Build Daten von einer API oder Datenbank abruft (statische Generierung), steht diese beim `docker build` nicht zur Verfügung. Markieren Sie solche Seiten als dynamisch oder sorgen Sie dafür, dass der Build ohne Backend funktioniert.
- Zum Stoppsignal (`--init`) und zu pnpm/yarn siehe die Hinweise in der [Express-Vorlage](../node-express/README.md#stolpersteine).
- Weitere Details: [Next.js-Dokumentation zu Deployment mit Docker](https://nextjs.org/docs/app/getting-started/deploying#docker).
