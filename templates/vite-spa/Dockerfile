# Template: single-page app built with Vite (Vue.js, React, Svelte, ...)
# A starting point, not a finished solution. Adapt every line marked with TODO.
#
# Node.js is only needed to BUILD the app. The result is static files
# (HTML/JS/CSS), which a small nginx image serves.
#
#   docker build -t myapp-frontend:1.0 .
#   docker run --rm -p 8080:80 myapp-frontend:1.0

# ---- build: compile the app into static files ----
FROM node:26-alpine AS build
WORKDIR /app

COPY package.json package-lock.json ./
RUN npm ci

COPY . .

# BUILD-TIME configuration: Vite writes VITE_* values into the JavaScript bundle.
# "/api" lets the browser call the same server; nginx forwards it to the backend.
ARG VITE_API_URL=/api
ENV VITE_API_URL=${VITE_API_URL}

RUN npm run build

# ---- runtime: only nginx and the built files ----
FROM nginx:1.30-alpine

# RUNTIME configuration, used by nginx.conf.template when the container starts.
# TODO: the service name and port of your backend in compose.yaml
ENV BACKEND_URL=http://backend:8000

# TODO: the build output folder (Vite: dist, Angular: dist/<project>/browser)
COPY --from=build /app/dist /usr/share/nginx/html
COPY nginx.conf.template /etc/nginx/templates/default.conf.template

# TODO: OCI labels - GHCR links the package to your repository and shows
# description and license on the package page (see tasks 4 and 6).
# LABEL org.opencontainers.image.title="myapp-frontend" \
#       org.opencontainers.image.source="https://github.com/<github-user>/<repository>" \
#       org.opencontainers.image.description="Frontend of my project" \
#       org.opencontainers.image.licenses="MIT"

EXPOSE 80

# busybox wget is available in the alpine image (curl is not)
HEALTHCHECK --interval=10s --timeout=3s --start-period=5s --retries=3 \
    CMD ["wget", "-q", "-O", "/dev/null", "http://127.0.0.1/"]
