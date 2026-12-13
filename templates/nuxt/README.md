# Vorlage: Nuxt

## Ansatz

`nuxt build` erzeugt im Verzeichnis `.output/` einen eigenständigen Node-Server (Nitro), der alle benötigten Abhängigkeiten bereits enthält. Ein **Multi-Stage-Build** baut die Anwendung mit allen Abhängigkeiten und übernimmt in das finale Image nur `.output/`.

## Anpassen

- Eine schnelle Route für den Healthcheck ergänzen, z. B. `server/api/health.ts` mit `export default defineEventHandler(() => "ok")`.
- Port bei Bedarf über `PORT` ändern.

## Konfiguration zur Laufzeit

Nuxt kann Werte aus `runtimeConfig` beim Start aus Umgebungsvariablen übernehmen, ohne neu zu bauen:

```ts
// nuxt.config.ts
export default defineNuxtConfig({
  runtimeConfig: {
    apiBase: "http://backend:8000",          // server-side only, override with NUXT_API_BASE
    public: { appName: "My App" },           // also in the browser, override with NUXT_PUBLIC_APP_NAME
  },
});
```

Damit erreicht der Nuxt-Server das Backend im Compose-Netzwerk unter seinem Dienstnamen, während Sie die Adresse je nach Umgebung über `environment:` setzen.

## Variante: rein statisch

Mit `ssr: false` bzw. `nuxt generate` entsteht eine statische Seite in `.output/public`. Dann benötigen Sie zur Laufzeit keinen Node-Server: Verwenden Sie den Ansatz der [SPA-Vorlage](../vite-spa) und kopieren Sie `.output/public` in das nginx-Image.

## Stolpersteine

- Der Server muss auf `0.0.0.0` lauschen (`HOST=0.0.0.0`), sonst ist er außerhalb des Containers nicht erreichbar.
- Zum Stoppsignal (`--init`) und zu pnpm/yarn siehe die Hinweise in der [Express-Vorlage](../node-express/README.md#stolpersteine).
