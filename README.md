# Praktikum Docker

## This is a repository for the Docker practical course at the University of Applied Sciences

Start by forking this repository to your own GitHub account. Then, clone it to your local machine to work on the tasks.

### Table of Contents

- [Basics](#basics)
- [Examples](#examples)
- [Tasks](#tasks)
- [Cheatsheet](#cheatsheet)

## Basics

Check the Basics folder for a PDF containing the basics of Docker and theoretical knowledge about how Docker works and commands.

## Examples

The [`examples`](examples) folder contains a small user management app: a Python **FastAPI** backend and a **Vue.js** frontend, plus a `docker-compose.yml` that runs both. The tasks build on this app. See [`examples/README.md`](examples/README.md).

## Tasks

Each task has its own folder with a README.md that contains the learning goals, the steps and the "done when" criteria. Work through them in order, because each task builds on the previous one.

| # | Task | Concepts |
| --- | ------ | ---------- |
| 1 | [Get to know Docker](tasks/1/README.md) | Images vs. containers, `docker run`, ports |
| 2 | [Run the examples with plain `docker`](tasks/2/README.md) | Build, run, logs, exec, networks & container DNS |
| 3 | [Write your own Dockerfile](tasks/3/README.md) | Dockerfile instructions, layer cache, `.dockerignore`, image size |
| 4 | [Multi-stage builds & best practices](tasks/4/README.md) | Multi-stage, build targets, non-root user, healthchecks, build-time vs. runtime config |
| 5 | [Docker Compose & volumes](tasks/5/README.md) | Compose, named volumes vs. bind mounts, `depends_on` + health |
| 6 | [Registries](tasks/6/README.md) | Tags, digests, pushing & pulling, multi-platform images |

## Cheatsheet

Here's a cheatsheet with the most important Docker commands and options you need to know for the practical course. This is not an exhaustive list, but it covers the most commonly used commands and options.

### Dockerfile Commands

### `FROM <image>[:<tag>]`

Specifies the base image to start building from. Usually the first instruction in a Dockerfile.

```dockerfile
FROM ubuntu:26.04
FROM node:26-alpine
```

### `RUN <command>`

Executes commands in a new layer on top of the current image.

```dockerfile
RUN apt-get update && apt-get install -y curl
RUN npm install
```

### `COPY <src> <dest>`

Copies files or directories from the build context into the image.

```dockerfile
COPY . /app
COPY package.json /app/
```

### `ADD <src> <dest>`

Similar to COPY but with additional features (can extract tar files and download from URLs). Prefer `COPY` unless you need one of these features, because its behaviour is easier to predict.

```dockerfile
ADD https://example.com/file.tar.gz /tmp/
```

### `WORKDIR <path>`

Sets the working directory for subsequent instructions.

```dockerfile
WORKDIR /app
```

### `ENV <key>=<value>`

Sets environment variables. They are available during the following build steps **and** in the running container. They can be overridden at runtime with `docker run -e`.

```dockerfile
ENV NODE_ENV=production
ENV PATH="/usr/local/bin:${PATH}"
```

### `EXPOSE <port>`

Documents which ports the container will listen on at runtime (doesn't actually publish them).

```dockerfile
EXPOSE 80
EXPOSE 80/tcp 443/tcp
```

### `CMD ["executable", "param1", "param2"]`

Provides the default command for the container. Only the last CMD takes effect, and arguments after the image name in `docker run IMAGE ...` replace it.

Use the JSON ("exec") form `["executable", "arg"]`. The shell form `CMD node app.js` wraps the command in `/bin/sh -c`. Depending on the shell, your app may then not receive the stop signal from `docker stop` and is killed after 10 seconds instead of shutting down cleanly.

```dockerfile
CMD ["node", "app.js"]
CMD ["nginx", "-g", "daemon off;"]
```

### `ENTRYPOINT ["executable", "param1", "param2"]`

Configures the container to run as an executable. CMD values will be appended as arguments.

```dockerfile
ENTRYPOINT ["npm", "start"]
```

### `VOLUME ["/data"]`

Marks a directory as a mount point. If you start the container without `-v` for that path, Docker silently creates an **anonymous** volume, which is easy to lose track of. Usually it is clearer to leave `VOLUME` out and mount a named volume explicitly with `docker run -v name:/data`.

```dockerfile
VOLUME ["/data"]
```

### `USER <username or UID>`

Sets the user that runs the following RUN instructions and the container's CMD/ENTRYPOINT. Containers run as `root` by default, so switching to an unprivileged user is a cheap security win. The `node` images already contain a `node` user; for other images, create one with `useradd`.

```dockerfile
RUN useradd --uid 10001 --no-create-home appuser
USER appuser
```

### `ARG <name>[=<default value>]`

Defines a variable that exists **only while the image is being built**. Set it with `docker build --build-arg NAME=value`. It is not available in the running container unless you copy it into an `ENV`. Never use ARG or ENV for secrets: their values are visible with `docker history`.

```dockerfile
ARG VERSION=latest
ARG BUILD_DATE
```

### `HEALTHCHECK`

Tells Docker how to test whether the container is still working. `docker ps` then shows `(healthy)` or `(unhealthy)`, and Compose can wait for it (`depends_on: condition: service_healthy`).

The command runs **inside** the container, so the tool has to exist there. `curl` is *not* included in `-slim` or `-alpine` images:

```dockerfile
# alpine images: busybox wget is available
HEALTHCHECK --interval=30s --timeout=3s CMD wget -q -O /dev/null http://127.0.0.1/ || exit 1
# python images: use Python itself
HEALTHCHECK --interval=30s --timeout=3s CMD ["python", "-c", "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/health')"]
```

### Example of a complete Dockerfile

```dockerfile
FROM node:16-alpine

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

# Start the application
CMD ["node", "server.js"]
```

### `.dockerignore`

Lists files that are **not** sent to Docker when building, so they cannot end up in the image. Keep it next to the Dockerfile and use it for dependencies, build output, local configuration and secrets:

```text
node_modules/
dist/
.env
.git/
```

### Basic Docker Commands

### `docker --version`

Shows the Docker version information.

### `docker info`

Displays system-wide information about Docker.

### `docker help`

Shows help information and lists all available commands.

## Container Management

### `docker run [OPTIONS] IMAGE [COMMAND] [ARG...]`

Creates and starts a new container from an image.

**Important Options:**

- `-d, --detach`: Run container in background

  ```
  docker run -d nginx
  ```

- `-p, --publish list`: Publish container's port(s) to the host

  ```
  docker run -p 8080:80 nginx  # Map port 80 in container to 8080 on host
  docker run -p 80:80 -p 443:443 nginx  # Map multiple ports
  ```

- `-v, --volume list`: Bind mount a volume

  ```
  docker run -v /host/path:/container/path nginx  # Bind mount
  docker run -v my_volume:/container/path nginx  # Named volume
  ```

- `--name string`: Assign a name to the container

  ```
  docker run --name my_container nginx
  ```

- `-e, --env list`: Set environment variables

  ```
  docker run -e MYSQL_ROOT_PASSWORD=secret mysql
  docker run -e MYSQL_ROOT_PASSWORD=secret -e MYSQL_DATABASE=mydb mysql
  ```

- `--network string`: Connect container to a network

  ```
  docker run --network my_network nginx
  ```

- `--rm`: Automatically remove the container when it exits

  ```
  docker run --rm alpine echo "Hello World"
  ```

- `-it`: Interactive session with terminal

  ```
  docker run -it ubuntu bash
  ```

- `--restart string`: Restart policy (no, on-failure, always, unless-stopped)

  ```
  docker run --restart always nginx
  ```

- `--memory`: Memory limit

  ```
  docker run --memory 512m nginx
  ```

- `--cpus`: Limit CPU usage

  ```
  docker run --cpus 0.5 nginx  # Use up to 50% of one CPU
  ```

**Complete Example:**

```
docker run -d --name web_server -p 8080:80 -v ./website:/usr/share/nginx/html --restart always nginx
```

### `docker ps`

Lists running containers.

### `docker ps -a`

Lists all containers (running and stopped).

### `docker start CONTAINER`

Starts one or more stopped containers.

### `docker stop CONTAINER`

Stops one or more running containers gracefully.

### `docker restart CONTAINER`

Restarts one or more containers.

### `docker kill CONTAINER`

Forces a running container to stop by sending a SIGKILL signal.

### `docker rm CONTAINER`

Removes one or more containers.

```
docker rm $(docker ps -aq)  # Remove all containers
```

### `docker exec [OPTIONS] CONTAINER COMMAND`

Runs a command in a running container.

```
docker exec -it my_container bash
```

### `docker logs CONTAINER`

Fetches the logs of a container (everything the app writes to stdout/stderr).

```
docker logs -f my_container        # follow new output live
docker logs --tail 50 my_container # only the last 50 lines
```

### `docker inspect CONTAINER|IMAGE`

Returns detailed information about a container or image.

## Image Management

### `docker images`

Lists all locally available images.

### `docker pull IMAGE[:TAG]`

Downloads an image from a registry.

```
docker pull nginx:latest
```

### `docker build [OPTIONS] PATH|URL`

Builds an image from a Dockerfile. `PATH` is the **build context**: the files that `COPY` can see.

```
docker build -t my_image:1.0 .                          # Dockerfile in the current directory
docker build -t my_image:1.0 -f other.Dockerfile .      # other Dockerfile
docker build --build-arg VITE_API_URL=/api -t web .     # set an ARG
docker build --target test -t my_image:test .           # build only up to the stage "test"
docker build --no-cache -t my_image:1.0 .               # ignore the layer cache
docker buildx build --platform linux/amd64,linux/arm64 -t user/my_image:1.0 --push .   # multi-platform
```

### `docker image history IMAGE`

Shows the layers of an image, the instruction that created each one and its size. Useful for finding out what makes an image big.

### `docker init`

Asks a few questions and generates a `Dockerfile`, `.dockerignore` and `compose.yaml` for your project. Good as a starting point that you then read and adjust.

### `docker rmi IMAGE`

Removes one or more images.

### `docker tag SOURCE_IMAGE[:TAG] TARGET_IMAGE[:TAG]`

Creates a tag TARGET_IMAGE that refers to SOURCE_IMAGE. The name decides where `docker push` sends the image:

```
docker tag my_image:1.0 myuser/my_image:1.0              # Docker Hub
docker tag my_image:1.0 ghcr.io/myuser/my_image:1.0      # GitHub Container Registry (lowercase!)
```

### `docker login [REGISTRY]`

Logs in to a registry (Docker Hub if no registry is given).

```
docker login
docker login ghcr.io -u myuser    # password: a GitHub personal access token
```

### `docker push IMAGE[:TAG]`

Pushes an image to a registry.

## Network Commands

### `docker network ls`

Lists all networks.

### `docker network create [OPTIONS] NETWORK`

Creates a new network.

```
docker network create my_network
```

Containers on the same **user-defined** network can reach each other by container name (e.g. `http://backend:8000`). On the default `bridge` network this does not work.

### `docker network connect NETWORK CONTAINER`

Connects a container to a network.

### `docker network disconnect NETWORK CONTAINER`

Disconnects a container from a network.

## Volume Commands

### `docker volume ls`

Lists all volumes.

### `docker volume create [OPTIONS] [VOLUME]`

Creates a new volume.

### `docker volume inspect VOLUME`

Displays detailed information on one or more volumes.

### `docker volume rm VOLUME`

Removes one or more volumes.

### Named volumes vs. bind mounts

```
docker run -v app-data:/app/data my_image        # named volume: managed by Docker, survives "docker rm"
docker run -v ./data:/app/data my_image          # bind mount: a folder on your machine, good for development
```

## Docker Compose

### `docker compose up [OPTIONS]`

Creates and starts the containers defined in `docker-compose.yml` / `compose.yaml`. Compose also creates a network for the project, so services reach each other by **service name**.

```
docker compose up -d           # start in the background
docker compose up -d --build   # rebuild images first (needed after code changes!)
```

### `docker compose build [SERVICE...]`

Builds (or rebuilds) the images of the services.

### `docker compose down [OPTIONS]`

Stops and removes the containers and networks created by `up`. **Volumes and images are kept** unless you ask for them to be removed:

```
docker compose down -v            # also remove named volumes (deletes your data!)
docker compose down --rmi local   # also remove images that were built by compose
```

### `docker compose exec SERVICE COMMAND`

Runs a command in a running service container.

```
docker compose exec backend sh
```

### `docker compose logs [OPTIONS] [SERVICE...]`

Views output from containers (`-f` to follow).

### `docker compose config`

Shows the final configuration after variables like `${TAG:-latest}` have been filled in. Good for finding mistakes in the YAML.

### `docker compose ps [OPTIONS] [SERVICE...]`

Lists containers from the compose project.

## System Commands

### `docker system df`

Shows Docker disk usage.

### `docker system prune`

Removes stopped containers, unused networks, dangling (untagged) images and the build cache. By default it does **not** remove tagged images or volumes.

```
docker system prune -a            # also remove all images not used by a container
docker system prune -a --volumes  # ... and unused volumes (deletes data!)
```

### `docker stats [CONTAINER...]`

Displays a live stream of container resource usage statistics.

```
docker stats
```
