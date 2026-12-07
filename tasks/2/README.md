# Task 2: Run the examples with plain `docker`

## Learning goals

After this task you can

- build images from existing Dockerfiles and run them
- debug containers with `docker logs` and `docker exec`
- explain why containers need a **user-defined network** to find each other by name
- tell **build-time** configuration apart from **runtime** configuration

Read the [examples README](../../examples/README.md) first. It explains the architecture of the app.

> Do **not** use `docker compose` in this task. The point is to see what Compose will later do for you.

## Steps

### 1. Without Docker

Start the backend and the frontend directly on your machine, as described in the examples README under *Development without Docker*. Create and edit a few users in the web interface, and look at the API at <http://localhost:8000/docs>. Stop both again afterwards, so that their ports are free.

### 2. The backend in a container

```bash
cd examples
docker build -t backend-example -f python/1_base_image.Dockerfile python
docker run -d --name backend -p 8000:8000 backend-example
```

- Open <http://localhost:8000/docs> and create a user.
- `docker logs backend`: where do these lines come from?
- `docker exec -it backend sh`: find the database file (`ls -l /app/data`).
- Remove the container (`docker rm -f backend`) and start a new one with the same `docker run` command. Is your user still there? (Keep the answer in mind for Task 5.)

### 3. The frontend in a container

```bash
docker build -t frontend-example -f vuejs/1_base_image.Dockerfile vuejs
docker run -d --name frontend -p 8080:80 frontend-example
```

Open <http://localhost:8080> and click "Get Users". The page loads, but loading the users fails with an error message. In the browser's developer tools (Network tab) you can see that the calls to `/api/users` fail with **502 Bad Gateway**.

Find out why. Read `vuejs/nginx.conf.template`: where does nginx forward `/api/` requests to? Can the name `backend` be resolved from inside the frontend container? (Try `docker exec frontend nslookup backend`.)

### 4. Connect the containers

```bash
docker rm -f frontend backend
docker network create user-app
docker run -d --name backend  --network user-app -p 8000:8000 backend-example
docker run -d --name frontend --network user-app -p 8080:80   frontend-example
```

The app should now work completely. Run `docker network inspect user-app` and find both containers.

### 5. Two kinds of configuration

The frontend image has two settings (see the table in the examples README):

- Start a frontend container with a different backend address *without rebuilding*: `docker run ... -e BACKEND_URL=http://does-not-exist:8000 ...`. What happens? Check the result with `docker exec <container> cat /etc/nginx/conf.d/default.conf`.
- Why can you **not** change `VITE_API_URL` with `-e`? Look at where it is used in `vuejs/1_base_image.Dockerfile`.

### 6. Change something

- Make the backend reachable on port **9000 on your machine** without changing any file.
- Now make the app *inside* the container listen on port 5000 instead of 8000. Which lines in the Dockerfile do you have to change, and does the frontend still work afterwards? What else do you have to adjust?
- Add a small feature to one of the apps (e.g. a new endpoint `GET /users/count`). Rebuild the image, replace the running container and test it.

## Done when

- [ ] The complete app runs from two containers started with `docker run`, connected through your own network.
- [ ] You can explain the 502 error from step 3.
- [ ] Your change from step 6 works in the container.

## Questions

1. What is the difference between `-p 9000:8000` and changing the port in `CMD`/`EXPOSE`?
2. Why could the frontend not find the backend on the default network, and why could it on `user-app`?
3. Give one example each of a setting that belongs in the image (build time) and one that belongs in `docker run` (runtime). Why does the difference matter when the same image should run in test and in production?
