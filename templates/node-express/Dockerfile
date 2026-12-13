# Template: Express / Node.js backend (plain JavaScript)
# A starting point, not a finished solution. Adapt every line marked with TODO.
# For TypeScript, see the multi-stage variant in README.md.
#
#   docker build -t myapp-backend:1.0 .
#   docker run --rm --init -p 3000:3000 myapp-backend:1.0

FROM node:26-alpine

ENV NODE_ENV=production

WORKDIR /app

# Dependencies first: this layer stays cached until package.json or the lockfile change.
# npm ci installs exactly the versions from package-lock.json; --omit=dev skips devDependencies.
COPY package.json package-lock.json ./
RUN npm ci --omit=dev

# The code stays owned by root: the app can read it, but not change it
COPY . .

# The node image already contains an unprivileged user "node"
USER node

# TODO: the port your app listens on (read it from process.env.PORT)
ENV PORT=3000

# TODO: OCI labels - GHCR links the package to your repository and shows
# description and license on the package page (see tasks 4 and 6).
# LABEL org.opencontainers.image.title="myapp-backend" \
#       org.opencontainers.image.source="https://github.com/<github-user>/<repository>" \
#       org.opencontainers.image.description="Backend of my project" \
#       org.opencontainers.image.licenses="MIT"

EXPOSE 3000

# TODO: add a lightweight endpoint such as GET /health. busybox wget is part of the alpine image.
HEALTHCHECK --interval=10s --timeout=3s --start-period=10s --retries=3 \
    CMD ["wget", "-q", "-O", "/dev/null", "http://127.0.0.1:3000/health"]

# TODO: your entry point. Start node directly, not via "npm start":
# npm does not pass on the stop signal from "docker stop".
CMD ["node", "src/index.js"]
