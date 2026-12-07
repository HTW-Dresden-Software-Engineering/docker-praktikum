# Task 4: Multi-stage builds and best practices

## Learning goals

After this task you can

- use **multi-stage builds** to keep build tools and test dependencies out of the final image
- run tests as part of a build with `--target`
- run a container as a **non-root user**
- add a **HEALTHCHECK** and read the health status
- **scan** an image for known vulnerabilities and reduce what is in it
- describe an image with **labels**

Background reading: [Shrink your image with multi-stage builds](https://docs.docker.com/learn/content/shrink-your-image-with-multi-stage-builds/).

## Steps

### 1. Compare the three backend Dockerfiles

The files in `examples/python` build on each other:
`1_base_image.Dockerfile` → `2_multi_stage.Dockerfile` → `3_production.Dockerfile`.

Open them side by side (e.g. `diff 1_base_image.Dockerfile 2_multi_stage.Dockerfile`) and write down what each step adds and why.

### 2. Tests in the build

```bash
cd examples/python
docker build -f 2_multi_stage.Dockerfile --target test -t backend:test .
docker build -f 2_multi_stage.Dockerfile -t backend:runtime .
```

- Break a test on purpose (change an expected value in `unit_tests.py`) and build both commands again. Which build fails, and which does not? Why? (Hint: the comment at the top of the Dockerfile.)
- Check that pytest is **not** in the runtime image: `docker run --rm backend:runtime pip list`.
- Undo your change to the test.

### 3. Non-root and healthcheck

```bash
docker build -f 1_base_image.Dockerfile  -t backend:v1 .
docker build -f 3_production.Dockerfile  -t backend:v3 .
docker run --rm backend:v1 id
docker run --rm backend:v3 id
docker run -d --name backend-v3 -p 8000:8000 backend:v3
docker ps          # watch the STATUS column for a few seconds
```

- What does `(health: starting)` → `(healthy)` mean? Where does the check come from?
- Make the container unhealthy, e.g. `docker exec backend-v3 sh -c 'chmod 000 /app/data'`, and watch `docker ps`. Remove the container afterwards.
- Why does the healthcheck use Python instead of `curl`?

### 4. The frontend

`examples/vuejs/1_base_image.Dockerfile` is also multi-stage.

- Compare the size of the final image with the size of the `build-stage` (`docker build --target build-stage -t frontend:build ...`). What makes up the difference?
- **Extra:** Make the frontend run as a non-root user. Hint: the image [`nginxinc/nginx-unprivileged`](https://hub.docker.com/r/nginxinc/nginx-unprivileged) runs as a normal user and therefore listens on port 8080, because ports below 1024 need root. What do you have to adjust in the Dockerfile, the nginx template and `docker run -p`?

### 5. Scan for vulnerabilities

Images contain an operating system and many libraries. Scanners compare them with databases of known vulnerabilities (CVEs). See [Image security](../../README.md#image-security) in the cheatsheet for the commands.

1. Scan `backend:v1` and `backend:v3` (only `HIGH` and `CRITICAL`), with either `docker scout cves` (needs a Docker Hub login) or Trivy (no account needed).
2. Where do the findings come from: your app's dependencies, Python's tools, or the Debian base system?
3. `3_production.Dockerfile` removes `pip` from the final image. Comment out that line, rebuild, and scan again. What changes? Why does the image not get smaller?
4. Scan once with and once without `--ignore-unfixed`. What is the difference, and which findings can you actually do something about?
5. **Extra:** scan `python:3.15-alpine` and compare the number of findings with `python:3.15-slim`.

### 6. Labels

`3_production.Dockerfile` contains `LABEL` instructions. Show them with `docker image inspect backend:v3 --format '{{json .Config.Labels}}'`. Change `org.opencontainers.image.source` to the URL of your fork (you'll need it in Task 6).

### 7. Apply it to your own project

Improve the Dockerfile from Task 3:

- [ ] Multi-stage: build tools / dev dependencies are not in the final image (if your project has a build step).
- [ ] Tests can be run in the build with `--target test` (if your project has tests).
- [ ] The container does not run as root.
- [ ] There is a `HEALTHCHECK` that works with the tools available in your image.
- [ ] Configuration that differs between environments (URLs, credentials) is set at **runtime** with environment variables, not baked into the image.
- [ ] A scan shows no `CRITICAL` vulnerabilities that already have a fix (`--ignore-unfixed`), or you can explain why not.
- [ ] The image has at least the OCI labels `title` and `source`.

## Done when

- [ ] You can explain what each of the three backend Dockerfiles adds.
- [ ] Your own image meets the checklist above, and `docker ps` shows it as `(healthy)`.

## Questions

1. What ends up in the final image of a multi-stage build, and what does not?
2. Why is running as root in a container a risk even though the container is isolated?
3. A healthcheck reports `healthy`. Does that mean the application works correctly? What does your healthcheck actually test?
4. Your scanner reports 50 vulnerabilities in an image that you built half a year ago and haven't changed since. How can that be, and what do you do?
