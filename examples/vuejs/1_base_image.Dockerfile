# Multi-stage build: Node.js + pnpm + all dev tools are needed to BUILD the
# app. The result is just static files (HTML/JS/CSS), so the final stage only
# needs a small web server. Nothing from the earlier stages ends up in the
# final image except what is copied with COPY --from.
#
#   docker build -t frontend -f 1_base_image.Dockerfile .                    # production image (last stage)
#   docker build -t frontend:dev --target dev -f 1_base_image.Dockerfile .   # dev server (see compose.dev.yaml)

# ---- deps: Node.js, pnpm and the project's dependencies ----
# A fixed major version (26) instead of "lts": "lts" silently jumps to the
# next Node.js major version when it becomes LTS.
FROM node:26-alpine AS deps

# Install the pnpm version from package.json ("packageManager").
# --allow-scripts=pnpm: npm only runs install scripts of packages you allow.
RUN npm install --global --allow-scripts=pnpm pnpm@12.25.1

WORKDIR /app

# Copy ONLY the dependency files first, so the install layer stays cached
# until package.json or the lockfile change.
COPY package.json pnpm-lock.yaml ./
# --frozen-lockfile: install exactly what pnpm-lock.yaml says, fail if it is outdated
RUN pnpm install --frozen-lockfile

# ---- dev: Vite dev server with hot reload, for development only ----
# Not part of the normal build: BuildKit skips stages the target does not need.
FROM deps AS dev
COPY . .
EXPOSE 5173
CMD ["pnpm", "dev", "--host", "0.0.0.0"]

# ---- build-stage: compile the app into static files ----
FROM deps AS build-stage
COPY . .

# BUILD-TIME configuration: Vite writes this value into the JavaScript bundle.
# Changing it requires rebuilding the image (docker build --build-arg VITE_API_URL=...).
# Default "/api": the browser calls the same server, and nginx forwards to the backend.
ARG VITE_API_URL=/api
ENV VITE_API_URL=${VITE_API_URL}
RUN pnpm build

# ---- production-stage: what actually ships ----
FROM nginx:1.30-alpine AS production-stage

# Metadata (see "docker image inspect"). GitHub uses ...source to link a
# package in ghcr.io to its repository - change it to your own fork.
LABEL org.opencontainers.image.title="vuejs-example" \
      org.opencontainers.image.description="Vue.js frontend of the Docker practical course example app" \
      org.opencontainers.image.source="https://github.com/HTW-Dresden-Software-Engineering/docker-praktikum"

# RUNTIME configuration: read by nginx.conf.template when the container starts.
# Override with: docker run -e BACKEND_URL=http://other-host:8000 ...
ENV BACKEND_URL=http://backend:8000

COPY --from=build-stage /app/dist /usr/share/nginx/html
COPY nginx.conf.template /etc/nginx/templates/default.conf.template

EXPOSE 80

# busybox wget is available in the alpine image (curl is not)
HEALTHCHECK --interval=10s --timeout=3s --start-period=5s --retries=3 \
    CMD ["wget", "-q", "-O", "/dev/null", "http://127.0.0.1/"]

CMD ["nginx", "-g", "daemon off;"]
