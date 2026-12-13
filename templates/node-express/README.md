# Vorlage: Express / Node.js-Backend

## Ansatz

Ein Node-Image installiert mit `npm ci --omit=dev` nur die Produktionsabhängigkeiten und startet die Anwendung direkt mit `node`. Der Ansatz gilt genauso für andere Node-Backends (Fastify, Koa, NestJS, Hono ...).

## Anpassen

- Einstiegspunkt im `CMD` (`src/index.js`) und Port anpassen.
- Die Anwendung muss auf `0.0.0.0` lauschen und den Port aus `process.env.PORT` lesen.
- Einen Endpunkt `GET /health` für den Healthcheck ergänzen.

## Variante: TypeScript (oder NestJS)

TypeScript muss vor dem Start kompiliert werden. Der Compiler ist eine `devDependency` und gehört deshalb in eine Build-Stage:

```dockerfile
FROM node:26-alpine AS build
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
RUN npm run build                          # writes the JavaScript to dist/

FROM node:26-alpine
ENV NODE_ENV=production
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev
COPY --from=build /app/dist ./dist
USER node
EXPOSE 3000
CMD ["node", "dist/index.js"]
```

## Stolpersteine

- **Stoppsignal:** Node beendet sich als erster Prozess im Container (PID 1) nicht von selbst bei `SIGTERM`. Ohne Vorkehrung wartet `docker stop` 10 Sekunden und beendet den Prozess dann hart. Abhilfe: `docker run --init` bzw. `init: true` in Compose, oder in der Anwendung `process.on("SIGTERM", ...)` behandeln.
- **pnpm oder yarn:** Ab Node.js 25 ist Corepack nicht mehr enthalten. Installieren Sie den Paketmanager explizit, z. B. `RUN npm install --global pnpm@<version>`, und verwenden Sie `pnpm install --frozen-lockfile --prod` mit `pnpm-lock.yaml` (siehe [`examples/vuejs/1_base_image.Dockerfile`](../../examples/vuejs/1_base_image.Dockerfile)).
- **Native Module** (z. B. `bcrypt`, `sqlite3`) werden für das Betriebssystem des Containers gebaut. Kopieren Sie deshalb niemals Ihr lokales `node_modules` in das Image; die `.dockerignore` verhindert das.
