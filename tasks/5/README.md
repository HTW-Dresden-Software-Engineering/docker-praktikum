# Task 5: Docker Compose and volumes

## Learning goals

After this task you can

- describe a multi-container application in a `docker-compose.yml`
- explain which `docker` commands Compose runs for you
- keep data across container restarts with **named volumes**, and use **bind mounts** for development
- make one service wait until another is actually ready
- limit the resources and the log size of a container
- pass passwords to containers as **secrets** instead of environment variables

Background reading in [Get started with Docker containers](https://docs.docker.com/learn/paths/get-started-with-docker-containers/):
*Keep data with volumes and bind mounts* and *Run a multi-container app with Compose*.

## Steps

### 1. Read the Compose file

Open `examples/docker-compose.yml`. For every block, write down the `docker` command (or option) from Task 2 that it replaces: `build`, `image`, `ports`, `environment`, `volumes`, the network ...

Then run `docker compose config` and compare its output with the file. What has been filled in?

### 2. Start the app

First clean up the containers and the network from Task 2, otherwise ports 8080 and 8000 are still in use:

```bash
docker rm -f frontend backend; docker network rm user-app
```

```bash
cd examples
docker compose up -d --build
docker compose ps
docker compose logs -f backend      # Ctrl+C to stop following
```

- In which order were the containers started? Why does the frontend wait for `Healthy` (see `depends_on`)?
- Which network did Compose create (`docker network ls`)? What are the containers called?

### 3. Data that survives

1. Create a few users at <http://localhost:8080>.
2. `docker compose down` and then `docker compose up -d`. Are the users still there?
3. Run `docker volume ls` and `docker volume inspect examples_backend-data`. Where does the data live?
4. `docker compose down -v` and `up -d` again. What happened to the users?
5. Compare this with step 2 of Task 2. What is the difference?

### 4. Bind mount instead of a named volume

Change the backend's volume in `docker-compose.yml` from `backend-data:/app/data` to `./python/data:/app/data` and start it again.

- Now you can see the database file `examples/python/data/users.db` on your own machine.
- On **Linux** the backend may fail with a permission error. The container runs as user `10001` (see `3_production.Dockerfile`), and your folder belongs to your own user. How could you fix that? Why does it work on Docker Desktop (Mac/Windows)?
- When is a bind mount the better choice, and when a named volume?

Undo the change afterwards.

### 5. Experiments

- Change some code in the backend and run `docker compose up -d`. Is your change active? What do you have to run instead?
- Remove `condition: service_healthy` from `depends_on` and restart with `docker compose down && docker compose up -d`. What changes?
- Set `TAG=2.0` in a file `examples/.env` and run `docker compose build`. Which images do you get?

### 6. Resource limits and logs

The services in `examples/docker-compose.yml` have `deploy.resources.limits` and a `logging` block. Both use the `x-logging` anchor at the top of the file.

1. Start the app and run `docker stats`. Which limits do you see?
2. Lower the backend's memory limit to `20M` and start it again. What happens? Check `docker inspect --format '{{.State.OOMKilled}}' <container>` and `docker compose ps`. Undo the change.
3. Where does Docker store the logs of a container, and why is `max-size` important on a server that runs for months? (`docker inspect --format '{{.LogPath}}' <container>`)

### 7. Secrets

Passwords in `environment:` end up in the Compose file (and maybe in Git) and are visible with `docker inspect`.

1. Read the section [Secrets](../../README.md#secrets) in the cheatsheet.
2. Start a PostgreSQL database with Compose. Its password must come from a **secret file** (`POSTGRES_PASSWORD_FILE`), and the data must be stored in a named volume.
3. Run `docker inspect` on the container and look for the password. Then look inside the container: `docker compose exec db cat /run/secrets/db_password`.
4. Make sure the password file can't be committed by accident.

### 8. Compose for your own project

Write a `docker-compose.yml` for your own project:

- [ ] All services of your project start with a single `docker compose up -d --build`.
- [ ] Services talk to each other by **service name**, not by `localhost` or IP addresses.
- [ ] Persistent data (database, uploads ...) is stored in a named volume.
- [ ] Settings that change between environments come from `environment:` / `${VARIABLES}`, not from the image.
- [ ] If one service needs another one to be ready, use a healthcheck + `condition: service_healthy`.
- [ ] Passwords and tokens are passed as secrets, not written into the Compose file.
- [ ] Every service has a memory limit and log rotation.
- [ ] **Extra:** add a real database (e.g. the official `postgres` image from step 7) with its own named volume.

## Done when

- [ ] You can show that the example's data survives `docker compose down` and is deleted by `docker compose down -v`.
- [ ] Your own project starts with `docker compose up -d --build` and meets the checklist above.

## Questions

1. Why could the frontend reach `http://backend:8000` under Compose without you creating a network?
2. What is the difference between `docker compose down`, `docker compose down -v` and `docker compose stop`?
3. Why does `depends_on` alone not guarantee that a database is ready when your app starts?
4. Why is a secret file safer than an environment variable for a password? What does it not protect against?
