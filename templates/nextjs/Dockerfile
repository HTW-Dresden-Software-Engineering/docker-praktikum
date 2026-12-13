# Template: Next.js
# A starting point, not a finished solution. Adapt every line marked with TODO.
#
# Requires  output: "standalone"  in next.config.(js|ts). Next.js then writes a
# minimal server with only the dependencies it really needs to .next/standalone.
#
#   docker build -t myapp-frontend:1.0 .
#   docker run --rm --init -p 3000:3000 myapp-frontend:1.0

# ---- build ----
FROM node:26-alpine AS build
WORKDIR /app

COPY package.json package-lock.json ./
RUN npm ci

COPY . .

ENV NEXT_TELEMETRY_DISABLED=1
# NEXT_PUBLIC_* variables are BUILD-TIME values: they are written into the
# browser bundle. Pass them with --build-arg if you need them:
# ARG NEXT_PUBLIC_API_URL=/api
# ENV NEXT_PUBLIC_API_URL=${NEXT_PUBLIC_API_URL}
RUN npm run build

# ---- runtime ----
FROM node:26-alpine

ENV NODE_ENV=production \
    NEXT_TELEMETRY_DISABLED=1 \
    HOSTNAME=0.0.0.0 \
    PORT=3000

WORKDIR /app

# TODO: remove this line if your project has no public/ folder
COPY --from=build /app/public ./public
# Owned by "node", because Next.js writes its cache to .next/cache at runtime
COPY --from=build --chown=node:node /app/.next/standalone ./
COPY --from=build --chown=node:node /app/.next/static ./.next/static

USER node

# TODO: OCI labels - GHCR links the package to your repository and shows
# description and license on the package page (see tasks 4 and 6).
# LABEL org.opencontainers.image.title="myapp-frontend" \
#       org.opencontainers.image.source="https://github.com/<github-user>/<repository>" \
#       org.opencontainers.image.description="Frontend of my project" \
#       org.opencontainers.image.licenses="MIT"

EXPOSE 3000

# TODO: a route that answers quickly, e.g. app/api/health/route.ts
HEALTHCHECK --interval=10s --timeout=3s --start-period=10s --retries=3 \
    CMD ["wget", "-q", "-O", "/dev/null", "http://127.0.0.1:3000/api/health"]

CMD ["node", "server.js"]
