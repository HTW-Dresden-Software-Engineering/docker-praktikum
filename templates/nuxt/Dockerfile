# Template: Nuxt (server-side rendering)
# A starting point, not a finished solution. Adapt every line marked with TODO.
#
# "nuxt build" writes a self-contained server to .output/ - it does not need
# node_modules at runtime, so the final image only contains .output/.
#
#   docker build -t myapp-frontend:1.0 .
#   docker run --rm --init -p 3000:3000 myapp-frontend:1.0

# ---- build ----
FROM node:26-alpine AS build
WORKDIR /app

COPY package.json package-lock.json ./
RUN npm ci

COPY . .
RUN npm run build

# ---- runtime ----
FROM node:26-alpine

ENV NODE_ENV=production \
    HOST=0.0.0.0 \
    PORT=3000

WORKDIR /app
COPY --from=build /app/.output ./.output

USER node

# TODO: OCI labels - GHCR links the package to your repository and shows
# description and license on the package page (see tasks 4 and 6).
# LABEL org.opencontainers.image.title="myapp-frontend" \
#       org.opencontainers.image.source="https://github.com/<github-user>/<repository>" \
#       org.opencontainers.image.description="Frontend of my project" \
#       org.opencontainers.image.licenses="MIT"

EXPOSE 3000

# TODO: a page or server route that answers quickly, e.g. server/api/health.ts
HEALTHCHECK --interval=10s --timeout=3s --start-period=10s --retries=3 \
    CMD ["wget", "-q", "-O", "/dev/null", "http://127.0.0.1:3000/api/health"]

CMD ["node", ".output/server/index.mjs"]
