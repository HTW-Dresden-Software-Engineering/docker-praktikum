# Praktikum Docker

Repository for the Docker practical course at the University of Applied Sciences.

Start by forking this repository to your own GitHub account. Then clone your fork to your local machine to work on the tasks.

## Table of Contents

- [Prerequisites](#prerequisites)
- [Basics](#basics)
- [Examples](#examples)
- [Tasks](#tasks)
- [Cheatsheet](#cheatsheet)
  - [Concepts at a glance](#concepts-at-a-glance)
  - [Dockerfile instructions](#dockerfile-instructions)
  - [Containers](#containers)
  - [Images and builds](#images-and-builds)
  - [Image security](#image-security)
  - [Registries](#registries)
  - [Networks](#networks)
  - [Volumes](#volumes)
  - [Docker Compose](#docker-compose)
  - [Cleaning up](#cleaning-up)
  - [Troubleshooting](#troubleshooting)

## Prerequisites

- [Docker Desktop](https://docs.docker.com/get-docker/) (Windows, macOS) or Docker Engine with the Compose plugin (Linux)
- Git and a GitHub account
- For running the examples without Docker: Python 3 and Node.js with pnpm (see [`examples/README.md`](examples/README.md))

Check your installation with `docker version` and `docker compose version`.

## Basics

The slides [`basics/docker-theorie.pdf`](basics/docker-theorie.pdf) (source: [`docker-theorie.pptx`](basics/docker-theorie.pptx), German) cover the theory: what containers are, how Docker works, and every concept used in the tasks.

## Examples

The [`examples`](examples) folder contains a small user management app: a Python **FastAPI** backend and a **Vue.js** frontend, plus a `docker-compose.yml` that runs both. The tasks build on this app. See [`examples/README.md`](examples/README.md).

## Tasks

Each task has its own folder with a README.md that contains the learning goals, the steps and the "done when" criteria. Work through them in order, because each task builds on the previous one.

| # | Task | Concepts |
| --- | --- | --- |
| 1 | [Get to know Docker](tasks/1/README.md) | Images vs. containers, `docker run`, ports |
| 2 | [Run the examples with plain `docker`](tasks/2/README.md) | Build, run, logs, exec, networks and container DNS, build-time vs. runtime config |
| 3 | [Write your own Dockerfile](tasks/3/README.md) | Dockerfile instructions, layer cache, `.dockerignore`, image size |
| 4 | [Multi-stage builds and best practices](tasks/4/README.md) | Multi-stage builds, build targets, non-root user, healthchecks, vulnerability scanning, labels |
| 5 | [Docker Compose and volumes](tasks/5/README.md) | Compose, named volumes vs. bind mounts, `depends_on` with healthchecks, resource limits, logging, secrets |
| 6 | [Working with registries](tasks/6/README.md) | Tags, digests, pushing and pulling, multi-platform images |
| 7 | [Developing with containers](tasks/7/README.md) | Dev vs. production setup, `docker compose watch`, hot reload, bind mounts for development |

## Cheatsheet

The most important Docker commands and options for this course. It is not a complete reference: `docker <command> --help` and the [Docker docs](https://docs.docker.com/reference/) have all the details.

In the examples, `my_container`, `my_image` and similar names are placeholders for your own names.

### Concepts at a glance

| Term | Meaning |
| --- | --- |
| **Image** | Read-only template for containers: a file system plus metadata (default command, ports, environment ...). Built from a Dockerfile. |
| **Container** | A running (or stopped) instance of an image. Gets its own writable layer, which is **deleted together with the container**. |
| **Layer** | Each `RUN`, `COPY` and `ADD` instruction creates a layer. Unchanged layers are taken from the **build cache** instead of being rebuilt. |
| **Build context** | The files sent to Docker when building (the `.` in `docker build .`). `COPY` can only see these files. |
| **Registry** | Server that stores images, e.g. Docker Hub or `ghcr.io`. |
| **Tag** | Human-readable name for an image version, e.g. `1.0` or `latest`. It can be moved to a different image at any time. |
| **Digest** | `sha256:...` hash of an image. It always refers to exactly the same image. |
| **Volume** | Storage managed by Docker that lives independently of containers. Used for data that must survive. |
| **Bind mount** | A folder from your machine mounted into a container. |
| **Network** | Connects containers. On a user-defined network, containers reach each other by name. |

### Dockerfile instructions

#### `FROM <image>[:<tag>] [AS <name>]`

Sets the base image. Every Dockerfile starts with it. Use a specific tag instead of `latest`, and prefer small variants (`-slim`, `-alpine`).

```dockerfile
FROM ubuntu:26.04
FROM node:26-alpine
FROM python:3.15-slim@sha256:08a4...   # pinned by digest: always exactly the same image
```

Each `FROM` starts a new **stage**. With `AS <name>` you can build multi-stage images: build in one stage and copy only the result into a small final stage. The final image is the last stage.

```dockerfile
FROM node:26-alpine AS build
WORKDIR /app
COPY . .
RUN npm ci && npm run build

FROM nginx:stable-alpine
COPY --from=build /app/dist /usr/share/nginx/html
```

#### `RUN <command>`

Runs a command while building and saves the result as a new layer.

```dockerfile
# update + install + clean up in ONE instruction: separate RUNs would keep the package lists in the image
RUN apt-get update \
    && apt-get install -y --no-install-recommends curl \
    && rm -rf /var/lib/apt/lists/*
RUN npm ci
```

#### `COPY [--chown=<user>] [--from=<stage>] <src> <dest>`

Copies files from the build context (or, with `--from`, from another stage) into the image.

```dockerfile
COPY package.json package-lock.json ./
COPY --chown=node:node . .
COPY --from=build /app/dist /usr/share/nginx/html
```

#### `ADD <src> <dest>`

Like `COPY`, but it can also unpack local tar archives and download URLs. Prefer `COPY` unless you need one of these features, because its behaviour is easier to predict.

```dockerfile
ADD https://example.com/file.tar.gz /tmp/
```

#### `WORKDIR <path>`

Sets the working directory for the following instructions and for the running container. Creates the directory if it doesn't exist. Use it instead of `RUN cd ...`, which only lasts for that one `RUN`.

```dockerfile
WORKDIR /app
```

#### `ENV <key>=<value>`

Sets environment variables. They are available during the following build steps **and** in the running container. They can be overridden at runtime with `docker run -e`.

```dockerfile
ENV NODE_ENV=production
ENV PATH="/usr/local/bin:${PATH}"
```

#### `ARG <name>[=<default value>]`

Defines a variable that exists **only while the image is being built**. Set it with `docker build --build-arg NAME=value`. It is not available in the running container unless you copy it into an `ENV`.

```dockerfile
ARG VERSION=latest
ARG VITE_API_URL=/api
ENV VITE_API_URL=${VITE_API_URL}
```

Never pass secrets (passwords, tokens) with `ARG` or `ENV`: their values can be read from the image, for example with `docker history`. Use a secret mount instead, which is only available during that one `RUN`:

```dockerfile
RUN --mount=type=secret,id=npmrc,target=/root/.npmrc npm ci
```

```bash
docker build --secret id=npmrc,src=$HOME/.npmrc -t my_image .
```

#### `EXPOSE <port>`

Documents which port the app listens on. It does **not** publish the port: that is what `docker run -p` does.

```dockerfile
EXPOSE 80
EXPOSE 80/tcp 443/tcp
```

#### `LABEL <key>=<value>`

Adds metadata to the image, visible with `docker image inspect`. Use the standard [OCI keys](https://github.com/opencontainers/image-spec/blob/main/annotations.md). GitHub uses `org.opencontainers.image.source` to link an image in `ghcr.io` to its repository.

```dockerfile
LABEL org.opencontainers.image.title="my-app" \
      org.opencontainers.image.source="https://github.com/myuser/my-app"
```

#### `USER <username or UID>`

Sets the user that runs the following `RUN` instructions and the container's `CMD`/`ENTRYPOINT`. Containers run as `root` by default, so switching to an unprivileged user is a cheap security win. The `node` images already contain a `node` user; for other images, create one with `useradd` (or `adduser` on Alpine).

```dockerfile
RUN useradd --uid 10001 --no-create-home appuser
USER appuser
```

#### `CMD ["executable", "param1", "param2"]`

The default command of the container. Only the last `CMD` takes effect, and anything after the image name in `docker run IMAGE ...` replaces it.

```dockerfile
CMD ["node", "server.js"]
CMD ["nginx", "-g", "daemon off;"]
```

Use the JSON ("exec") form `["executable", "arg"]`. The shell form `CMD node server.js` wraps the command in `/bin/sh -c`. Depending on the shell, your app may then not receive the stop signal from `docker stop` and is killed after 10 seconds instead of shutting down cleanly.

#### `ENTRYPOINT ["executable", "param1"]`

Makes the container behave like a fixed program. `CMD`, or the arguments after the image name in `docker run`, are appended as parameters:

```dockerfile
ENTRYPOINT ["ping", "-c", "3"]
CMD ["localhost"]
```

```bash
docker run my_ping                # runs: ping -c 3 localhost
docker run my_ping example.com    # runs: ping -c 3 example.com
```

#### `HEALTHCHECK`

Tells Docker how to test whether the container still works. `docker ps` then shows `(healthy)` or `(unhealthy)`, and Compose can wait for it (`depends_on: condition: service_healthy`).

The command runs **inside** the container, so the tool has to exist there. `curl` is *not* included in `-slim` or `-alpine` images:

```dockerfile
# alpine images: busybox wget is available
HEALTHCHECK --interval=30s --timeout=3s CMD wget -q -O /dev/null http://127.0.0.1/ || exit 1
# python images: use Python itself
HEALTHCHECK --interval=30s --timeout=3s CMD ["python", "-c", "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/health')"]
```

#### `VOLUME ["/data"]`

Marks a directory as a mount point. If you start the container without `-v` for that path, Docker silently creates an **anonymous** volume, which is easy to lose track of. Usually it is clearer to leave `VOLUME` out and mount a named volume explicitly with `docker run -v name:/data`.

```dockerfile
VOLUME ["/data"]
```

#### `.dockerignore`

Lists files that are **not** sent to Docker when building, so they cannot end up in the image. Put it in the root of the build context and list dependencies, build output, local configuration and secrets:

```text
node_modules/
dist/
.env
.git/
```

#### Example of a complete Dockerfile

```dockerfile
FROM node:26-alpine

# Set working directory
WORKDIR /app

# Copy dependency files first: the install step below stays cached
# until package.json or package-lock.json change
COPY package.json package-lock.json ./

# Install exactly the versions from the lockfile, without devDependencies
RUN npm ci --omit=dev

# Copy application code (owned by the unprivileged "node" user)
COPY --chown=node:node . .

# Directory for persistent data - mount a volume here at runtime:
#   docker run -v app-data:/app/data ...
RUN mkdir -p /app/data && chown node:node /app/data

# Set environment variables
ENV NODE_ENV=production
ENV PORT=3000

# Expose port (documentation only - publish it with docker run -p)
EXPOSE 3000

# Don't run as root
USER node

# Check that the app answers (busybox wget is part of the alpine image)
HEALTHCHECK --interval=30s --timeout=3s CMD wget -q -O /dev/null http://127.0.0.1:3000/ || exit 1

# Start the application
CMD ["node", "server.js"]
```

The example apps in [`examples/python`](examples/python) show the same ideas step by step: `1_base_image` → `2_multi_stage` → `3_production`.

### Containers

#### `docker run [OPTIONS] IMAGE [COMMAND] [ARG...]`

Creates and starts a new container from an image. If the image is not on your machine, it is pulled first.

| Option | Meaning | Example |
| --- | --- | --- |
| `-d` | Run in the background (detached) | `docker run -d nginx` |
| `-p HOST:CONTAINER` | Publish a container port on your machine | `docker run -p 8080:80 nginx` |
| `--name` | Give the container a name | `docker run --name web nginx` |
| `-e KEY=value` | Set an environment variable | `docker run -e POSTGRES_PASSWORD=secret postgres` |
| `--env-file` | Read environment variables from a file | `docker run --env-file .env my_image` |
| `-v VOLUME:PATH` | Mount a named volume | `docker run -v app-data:/app/data my_image` |
| `-v ./DIR:PATH` | Bind-mount a folder from your machine | `docker run -v ./website:/usr/share/nginx/html nginx` |
| `--network` | Connect to a network | `docker run --network my_network nginx` |
| `--rm` | Remove the container when it stops | `docker run --rm alpine echo "Hello World"` |
| `-it` | Interactive, with a terminal | `docker run -it --rm ubuntu bash` |
| `--restart` | Restart policy: `no`, `on-failure`, `always`, `unless-stopped` | `docker run --restart unless-stopped nginx` |
| `--platform` | Run an image for a different CPU architecture (slower, emulated) | `docker run --platform linux/amd64 my_image` |
| `--memory`, `--cpus` | Limit memory / CPU | `docker run --memory 512m --cpus 0.5 nginx` |
| `--read-only` | Make the container's file system read-only (writable only through volumes) | `docker run --read-only -v app-data:/app/data my_image` |

Options always come **before** the image name. Everything after it is passed to the container as its command.

**Complete example:**

```bash
docker run -d --name web_server -p 8080:80 -v ./website:/usr/share/nginx/html --restart unless-stopped nginx
```

#### Managing containers

```bash
docker ps                     # running containers
docker ps -a                  # all containers, including stopped ones
docker stop my_container      # stop gracefully (SIGTERM, after 10 s SIGKILL)
docker start my_container     # start a stopped container again
docker restart my_container
docker kill my_container      # stop immediately (SIGKILL)
docker rm my_container        # remove a stopped container
docker rm -f my_container     # stop and remove in one step
```

#### Looking inside

```bash
docker logs my_container                 # everything the app wrote to stdout/stderr
docker logs -f --tail 50 my_container    # last 50 lines, then follow new output
docker exec -it my_container sh          # open a shell (use bash if the image has it - alpine images don't)
docker exec my_container ls /app         # run a single command
docker cp my_container:/app/data/users.db .   # copy a file out of a container (works the other way, too)
docker inspect my_container              # all details as JSON
docker inspect -f '{{.State.Health.Status}}' my_container   # just one value
docker stats                             # live CPU and memory usage
```

### Images and builds

#### `docker build [OPTIONS] PATH`

Builds an image from a Dockerfile. `PATH` is the **build context**: the files that `COPY` can see.

```bash
docker build -t my_image:1.0 .                          # Dockerfile in the current directory
docker build -t my_image:1.0 -f other.Dockerfile .      # a different Dockerfile
docker build --build-arg VITE_API_URL=/api -t web .     # set an ARG
docker build --target test -t my_image:test .           # build only up to the stage "test"
docker build --no-cache -t my_image:1.0 .               # ignore the layer cache
docker build --progress=plain -t my_image:1.0 .         # show the full output of every step
docker buildx build --platform linux/amd64,linux/arm64 -t myuser/my_image:1.0 --push .   # multi-platform
```

#### Working with images

```bash
docker image ls                       # local images (short form: docker images)
docker pull nginx:stable-alpine       # download an image
docker image history my_image:1.0     # layers and their sizes: what makes the image big?
docker image inspect -f '{{.Architecture}}' my_image:1.0   # amd64 or arm64?
docker rmi my_image:1.0               # remove an image
```

#### `docker init`

Asks a few questions and generates a `Dockerfile`, `.dockerignore` and `compose.yaml` for your project. Good as a starting point that you then read and adjust.

### Image security

Images contain a whole operating system plus libraries, and new vulnerabilities (CVEs) are found in them all the time. Scan your images regularly and rebuild them when the base image gets fixes.

```bash
docker scout quickview my_image:1.0                          # overview (needs a free Docker Hub login)
docker scout cves --only-severity critical,high my_image:1.0  # list the vulnerabilities

# Open-source alternative without an account: Trivy, run as a container
docker save my_image:1.0 -o image.tar
docker run --rm -v "$PWD":/scan -v trivy-cache:/root/.cache aquasec/trivy:0.77.0 \
  image --input /scan/image.tar --scanners vuln --severity HIGH,CRITICAL --ignore-unfixed
# images in a registry can be scanned directly, without docker save
docker run --rm -v trivy-cache:/root/.cache aquasec/trivy:0.77.0 image --scanners vuln python:3.15-slim
```

`--ignore-unfixed` hides problems for which no fix exists yet, because you can't do anything about those right now. Typical fixes:

- Use a newer or smaller base image (`-slim`, `-alpine`, distroless): what is not in the image cannot be vulnerable.
- Update your own dependencies (the lockfile).
- Remove tools that are only needed for building from the final image, for example with a multi-stage build.

### Registries

An image name has the form `[REGISTRY/]NAMESPACE/NAME[:TAG]`. Without a registry, Docker Hub is used, and without a tag, `latest` is used.

```bash
docker login                                     # Docker Hub
docker login ghcr.io -u myuser                   # GitHub Container Registry, password: a personal access token

docker tag my_image:1.0 myuser/my_image:1.0              # name for Docker Hub
docker tag my_image:1.0 ghcr.io/myuser/my_image:1.0      # name for GHCR (lowercase!)
docker push ghcr.io/myuser/my_image:1.0

docker buildx imagetools inspect ghcr.io/myuser/my_image:1.0   # digest and platforms of an image in the registry
docker pull ghcr.io/myuser/my_image@sha256:...                 # pull exactly one version, by digest
```

### Networks

Containers on the same **user-defined** network reach each other by container name (e.g. `http://backend:8000`). On the default `bridge` network this does not work.

```bash
docker network create my_network
docker run -d --name backend --network my_network my_backend
docker network ls
docker network inspect my_network               # which containers are connected?
docker network connect my_network my_container  # add a running container
docker network disconnect my_network my_container
docker network rm my_network
```

`localhost` inside a container means **that container itself**, not your machine and not other containers.

### Volumes

```bash
docker volume create app-data
docker volume ls
docker volume inspect app-data      # where is the data stored?
docker volume rm app-data           # deletes the data!
```

| | Named volume | Bind mount |
| --- | --- | --- |
| Syntax | `-v app-data:/app/data` | `-v ./data:/app/data` |
| Managed by | Docker | You (a normal folder) |
| Good for | Databases and other data in production | Development: editing code or looking at files from your machine |
| Initial content | Copied from the image if the volume is new and empty | Your folder hides whatever the image had at that path |

Both survive `docker rm`. Only `docker volume rm` (or `docker compose down -v`) deletes a named volume.

### Docker Compose

Compose describes several containers in one file (`compose.yaml` or `docker-compose.yml`). It creates a network for the project, so services reach each other by **service name**.

```yaml
services:
  backend:
    build: ./backend                 # build from ./backend/Dockerfile
    image: myuser/backend:1.0        # name of the built image
    environment:
      DB_PATH: /app/data/users.db
    volumes:
      - backend-data:/app/data       # named volume, declared below
    healthcheck:                     # optional if the Dockerfile has a HEALTHCHECK
      test: ["CMD", "python", "-c", "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/health')"]
      interval: 10s

  frontend:
    build: ./frontend
    ports:
      - "8080:80"                    # HOST:CONTAINER
    depends_on:
      backend:
        condition: service_healthy   # wait until the backend is healthy, not just started

volumes:
  backend-data:
```

A complete, working example is [`examples/docker-compose.yml`](examples/docker-compose.yml).

```bash
docker compose up -d                # create and start everything in the background
docker compose up -d --build        # rebuild images first (needed after code changes!)
docker compose ps                   # status of the services
docker compose logs -f backend      # follow the logs of one service
docker compose exec backend sh      # shell in a running service
docker compose stop                 # stop the containers, but keep them
docker compose down                 # stop and remove containers and the network (volumes stay)
docker compose down -v              # ... and remove the named volumes (deletes your data!)
docker compose build                # only build the images
docker compose push                 # push the images to the names given under "image:"
docker compose config               # show the final config after ${VARIABLES} are filled in
```

Compose reads variables like `${TAG:-latest}` from your shell or from a `.env` file next to the Compose file. Use `-f` to choose a different file: `docker compose -f compose.dev.yaml up`.

#### Resource limits and logging

```yaml
services:
  backend:
    deploy:
      resources:
        limits:
          cpus: "1.0"            # at most one CPU core
          memory: 256M           # the container is killed (OOM) if it needs more
    logging:
      driver: json-file
      options:
        max-size: "10m"          # rotate the log file at 10 MB ...
        max-file: "3"            # ... and keep at most 3 files
```

Without these limits, one container can use all the memory of the machine, and its logs grow until the disk is full. Check the limits with `docker stats`.

#### Secrets

Don't write passwords into the Compose file or into `environment:`, where they show up in `docker inspect`. Compose mounts secrets as files under `/run/secrets/<name>`. Many official images can read their password from such a file (`..._FILE` variables):

```yaml
services:
  db:
    image: postgres:19-alpine
    environment:
      POSTGRES_PASSWORD_FILE: /run/secrets/db_password
    secrets:
      - db_password

secrets:
  db_password:
    file: ./db_password.txt      # keep this file out of Git!
```

#### Development with `watch`

`docker compose watch` starts the services and then copies changed files into the running containers (`sync`) or rebuilds the image (`rebuild`). You edit the code on your machine, and the app in the container reloads.

```yaml
services:
  backend:
    build: ./backend
    command: ["uvicorn", "main:app", "--host", "0.0.0.0", "--reload"]
    develop:
      watch:
        - action: sync           # copy changes into the container
          path: ./backend/main.py
          target: /app/main.py
        - action: rebuild        # rebuild the image when dependencies change
          path: ./backend/requirements.txt
```

```bash
docker compose -f compose.dev.yaml watch
```

A working setup for the example app is [`examples/compose.dev.yaml`](examples/compose.dev.yaml).

### Cleaning up

```bash
docker system df                    # how much space do images, containers, volumes and cache use?
docker container prune              # remove all stopped containers
docker image prune                  # remove dangling (untagged) images
docker image prune -a               # remove all images not used by any container
docker volume prune                 # remove unused anonymous volumes (add -a for named ones, too: deletes data!)
docker builder prune                # remove the build cache
docker system prune                 # stopped containers, unused networks, dangling images, build cache
docker system prune -a --volumes    # everything unused, including images and volumes (deletes data!)
```

### Troubleshooting

| Problem | Likely cause and fix |
| --- | --- |
| `Cannot connect to the Docker daemon` | Docker Desktop / the Docker service is not running. Start it and check with `docker version`. |
| `port is already allocated` / `address already in use` | Another container or program uses the host port. Find it with `docker ps`, or choose another host port: `-p 8081:80`. |
| Container stops right after `docker run` | The main process ended or crashed. Look at `docker logs my_container`. |
| `Conflict. The container name "/web" is already in use` | A container with that name still exists, maybe stopped. `docker rm -f web`. |
| Code changes don't show up | The image is not rebuilt automatically. `docker build ...` and start a new container, or `docker compose up -d --build`. |
| Containers can't reach each other by name | They are not on the same user-defined network. Use `--network`, or Compose. Don't use `localhost` between containers. |
| App in the container is not reachable from the browser | Port not published (`-p`), or the app only listens on `127.0.0.1` inside the container. It must listen on `0.0.0.0`. |
| `exec format error` / `no matching manifest for linux/amd64` | The image was built for another CPU architecture (e.g. on an Apple Silicon Mac). Build with `--platform linux/amd64,linux/arm64`. |
| `permission denied` when writing to a volume | The container runs as a non-root user that doesn't own the directory. Create it with `chown` in the Dockerfile, or fix the folder's owner for bind mounts. |
| `exec: "bash": executable file not found` | The image has no bash (e.g. alpine). Use `sh`. |
| Container restarts again and again, `docker inspect` shows `OOMKilled: true` | It needed more memory than its limit. Raise `--memory` / `limits.memory`, or find out why the app uses so much. |
| Disk is full | `docker system df`, then the commands under [Cleaning up](#cleaning-up). |
