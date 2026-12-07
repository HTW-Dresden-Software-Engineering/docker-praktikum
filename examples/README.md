# Example Application: User Management System

A small application with a Python FastAPI backend and a Vue.js frontend. It is a simple user management system with CRUD operations, and it is the example the tasks in [`../tasks`](../tasks) build on.

## Architecture

```text
 Browser
    │  http://localhost:8080
    ▼
┌──────────────────────────┐   /api/...    ┌──────────────────────────┐
│ frontend (nginx, port 80)│ ────────────► │ backend (FastAPI, 8000)  │
│ serves the built Vue app │  http://      │ REST API                 │
│ + forwards /api/ calls   │  backend:8000 │ SQLite in /app/data ─────┼──► volume "backend-data"
└──────────────────────────┘               └──────────────────────────┘
          (both containers are on the same Docker network)
```

### Backend (`python/`)

- **Technology**: Python with FastAPI, data stored in SQLite (one file)
- **Port**: 8000
- **Configuration** (environment variables, read at runtime):
  - `DB_PATH`: location of the database file (default `data/users.db`)
  - `CORS_ORIGINS`: comma-separated list of other websites that may call the API from the browser (default `http://localhost:5173`, the Vite dev server)
- **Dependencies**: `requirements.in` lists the direct dependencies. `requirements.txt` is generated from it and pins **every** package, including indirect ones, like a lockfile. The same applies to `requirements-dev.in` → `requirements-dev.txt`.
- **Dockerfiles**, one step per file. Compare them side by side:

  | File | What it adds |
  | ------ | -------------- |
  | `1_base_image.Dockerfile` | The minimum: base image, install dependencies, copy code, start. Layer order chosen for caching. |
  | `2_multi_stage.Dockerfile` | Multi-stage build: a `test` stage runs the unit tests, the final image contains no test tools. |
  | `3_production.Dockerfile` | Non-root user, data directory for a volume, `HEALTHCHECK`, labels, no `pip` in the final image, container-friendly Python settings. |

### Frontend (`vuejs/`)

- **Technology**: Vue.js with TypeScript, built with Vite
- **Port**: 80
- **Dockerfile**: `1_base_image.Dockerfile`, a multi-stage build:
  - `deps`: Node.js, pnpm and the dependencies from `pnpm-lock.yaml`
  - `dev`: Vite dev server with hot reload (only for `compose.dev.yaml`)
  - `build-stage`: builds the app into static files
  - `production-stage` (final): nginx serves the static files and forwards `/api/` to the backend
- **Configuration**, at two different points in time:

  | Setting | When it is applied | How to change it |
  |---------|--------------------|------------------|
  | `VITE_API_URL` (default `/api`) | **Build time**: written into the JavaScript bundle | `docker build --build-arg VITE_API_URL=...` (needs a rebuild) |
  | `BACKEND_URL` (default `http://backend:8000`) | **Runtime**: read by nginx when the container starts | `docker run -e BACKEND_URL=...` (no rebuild) |

## Prerequisites

- [Docker Desktop](https://docs.docker.com/get-docker/) or Docker Engine with the Compose plugin (`docker compose version` should work)

## Running the application

### Option A: Docker Compose (everything at once)

`docker-compose.yml` is the **production-like** setup: built images, nginx, healthchecks, resource limits.

```bash
cd examples
docker compose up -d --build
```

- Frontend: <http://localhost:8080>
- Backend API: <http://localhost:8000> (Swagger UI: <http://localhost:8000/docs>)

```bash
docker compose ps          # status, including (healthy)
docker compose logs -f     # follow the logs of all services
docker compose down        # stop and remove containers + network (data is kept)
docker compose down -v     # ... and also delete the database volume
```

### Option B: plain `docker` commands (what Compose does for you)

```bash
cd examples

docker build -t backend-example  -f python/1_base_image.Dockerfile python
docker build -t frontend-example -f vuejs/1_base_image.Dockerfile  vuejs

# A user-defined network gives the containers DNS: they find each other by name
docker network create user-app

# The container NAME "backend" is what nginx in the frontend looks for
docker run -d --name backend  --network user-app -p 8000:8000 backend-example
docker run -d --name frontend --network user-app -p 8080:80   frontend-example
```

If you start the frontend without the backend, or not on the same network, the page still loads but every API call fails with `502 Bad Gateway`. The page shows an error message.

### Option C: development setup with automatic reload

`compose.dev.yaml` runs the Vite dev server and `uvicorn --reload`. `docker compose watch` copies your code changes into the running containers.

```bash
cd examples
docker compose -f compose.dev.yaml watch
```

- Frontend (Vite dev server): <http://localhost:5173>
- Backend: <http://localhost:8000>

## API endpoints

- `GET /users`: list all users
- `GET /users/{id}`: get a user by ID
- `POST /users`: create a new user
- `PUT /users/{id}`: update a user
- `PATCH /users/{id}`: partially update a user
- `DELETE /users/{id}`: delete a user
- `GET /health`: health check (used by the Docker `HEALTHCHECK`)

## Development without Docker

### Backend

```bash
cd examples/python
python -m venv venv && source venv/bin/activate
pip install -r requirements-dev.txt     # app + test dependencies (all versions pinned)
uvicorn main:app --reload --port 8000
python -m pytest unit_tests.py           # run the tests
```

`requirements.txt` lists only what the app needs to run. `requirements-dev.txt` adds the test tools. The production image installs only the first one.

To add or update a dependency, edit `requirements.in` (or `requirements-dev.in`) and regenerate the pinned files with the commands at the top of `requirements.in`.

### Frontend

```bash
cd examples/vuejs
pnpm install
pnpm dev        # http://localhost:5173, talks to http://localhost:8000 (see .env)
```

See the [Vue.js README](vuejs/README.md) for more information.
