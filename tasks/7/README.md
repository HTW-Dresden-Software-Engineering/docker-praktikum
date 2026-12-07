# Task 7: Developing with containers

## Learning goals

After this task you can

- develop an application while it runs in containers, with automatic reload
- explain the difference between a **development** and a **production** setup of the same app
- use `docker compose watch` and choose between `sync` and `rebuild`
- tell when a bind mount is a good fit for development, and when it isn't

## Background

Up to now, every code change meant: rebuild the image, replace the container. That is right for production, but too slow while you are programming. In development you want:

- the tools of the project (Python, Node.js, pnpm ...) **in the container**, so nobody has to install them locally in the right version
- your code changes **in the running container within a second**
- a server that reloads automatically (`uvicorn --reload`, Vite's hot module replacement)

Read the section [Development with `watch`](../../README.md#development-with-watch) in the cheatsheet.

## Steps

### 1. Start the development setup

```bash
cd examples
docker compose down                              # the production setup uses the same ports
docker compose -f compose.dev.yaml watch
```

Leave this terminal open. It shows the logs and every sync.

- Frontend (Vite dev server): <http://localhost:5173>
- Backend (with `--reload`): <http://localhost:8000/docs>

### 2. Change code while it runs

1. Change the title in `vuejs/src/App.vue`. Watch the terminal and the browser. Did you have to reload the page?
2. Add a new endpoint in `python/main.py`, e.g. `GET /users/count`. Look at the terminal: what happens in the backend container? Test the endpoint.
3. Add a dependency to the backend (add it to `requirements.in` and regenerate `requirements.txt`, as described in `requirements.in`). What does Compose do now, and why does a `sync` not suffice here?

### 3. Compare development and production

Put `examples/compose.dev.yaml` next to `examples/docker-compose.yml` and answer:

| | `docker-compose.yml` | `compose.dev.yaml` |
| --- | --- | --- |
| Which Dockerfile stage is used (`target`)? | | |
| Which process serves the frontend? | | |
| How does the browser reach the API (URL, proxy or CORS)? | | |
| Runs as non-root? Healthcheck? | | |
| How do code changes get into the container? | | |

Why does the backend in `compose.dev.yaml` need `CORS_ORIGINS`, and the production setup doesn't?

### 4. Bind mount instead of `watch`

`watch` copies files *into* the container. The older alternative is a **bind mount** of the source folder.

1. Copy `compose.dev.yaml` to `compose.bind.yaml` and replace the `develop:` block of the backend with a bind mount: `./python:/app`.
2. Start it with `docker compose -f compose.bind.yaml up`, change `main.py`, and check that the server reloads.
3. Where does the SQLite file end up now? Why?
4. What would go wrong if you did the same for the frontend (`./vuejs:/app`)? Hint: where are the `node_modules` of the container, and which operating system were they installed for?

### 5. Your own project

- [ ] Your project has a development setup (e.g. `compose.dev.yaml`) that starts everything with one command.
- [ ] Code changes are active within a few seconds, without a manual rebuild.
- [ ] Changing the dependencies triggers a rebuild.
- [ ] The production setup is unchanged: no dev servers, no reload, no source code mounts.

## Done when

- [ ] You can change frontend and backend code of the example and see the result without restarting anything by hand.
- [ ] Your table from step 3 is complete.
- [ ] Your own project has a working development setup.

## Questions

1. What is the difference between the `sync` and the `rebuild` action of `docker compose watch`?
2. Why should the production image not contain the dev server or `--reload`?
3. Bind mount or `watch`: which one would you use for a project with a `node_modules` folder, and why?
