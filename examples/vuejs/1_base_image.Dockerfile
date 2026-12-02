# Multi-stage build: stage 1 needs Node.js + pnpm + all dev tools to BUILD the
# app. The result is just static files (HTML/JS/CSS), so stage 2 only needs a
# small web server. Nothing from stage 1 ends up in the final image except
# what we copy with COPY --from.

# ---- build stage ----
FROM node:lts-alpine AS build-stage

# Install the pnpm version given in package.json ("packageManager").
# (Corepack, which used to do this automatically, is no longer bundled with Node.)
RUN npm install --global pnpm@12.25.1

WORKDIR /app

# Copy ONLY the dependency files first, so the install layer stays cached
# until package.json or the lockfile change.
COPY package.json pnpm-lock.yaml ./
# --frozen-lockfile: install exactly what pnpm-lock.yaml says, fail if it is outdated
RUN pnpm install --frozen-lockfile

COPY . .

# BUILD-TIME configuration: Vite writes this value into the JavaScript bundle.
# Changing it requires rebuilding the image (docker build --build-arg VITE_API_URL=...).
# Default "/api": the browser calls the same server, and nginx forwards to the backend.
ARG VITE_API_URL=/api
ENV VITE_API_URL=${VITE_API_URL}
RUN pnpm build

# ---- production stage ----
FROM nginx:stable-alpine AS production-stage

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
