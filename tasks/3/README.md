# Task 3: Write your own Dockerfile

## Learning goals

After this task you can

- write a Dockerfile for an application of your own
- order Dockerfile instructions so that the **layer cache** makes rebuilds fast
- keep unwanted files out of the image with `.dockerignore`
- find out why an image is big, and make it smaller

Background reading in Docker's learning path [Build and share your own images](https://docs.docker.com/learn/paths/build-and-share-your-own-images/):
*Write your first Dockerfile* and *How image layers and the build cache work*.

## Steps

### 1. Experiment with the layer cache (example backend)

Work in `examples/python`.

1. Build the image twice in a row and compare how long it takes:

   ```bash
   docker build -t cache-test -f 1_base_image.Dockerfile .
   ```

   Which steps show `CACHED` the second time?

2. Change something in `main.py` (e.g. the text in `read_root`) and build again. Which steps run again?
3. Now copy the Dockerfile to `bad.Dockerfile` and change the order: put `COPY main.py .` **before** `RUN pip install ...`. Change `main.py` again and build with `bad.Dockerfile`. What is different, and why?
4. Run `docker image history cache-test`. Which layer is the biggest?

### 2. Base images and image size

Build the backend with different base images and compare the sizes with `docker images`. Change the `FROM` line, and remove the `@sha256:...` part:

- `python:3.15`
- `python:3.15-slim`
- `python:3.15-alpine`

Does the app still work with every variant? What do you lose with the smaller images (try `docker run --rm -it <image> bash`)?

### 3. `.dockerignore`

1. Create a large dummy file in `examples/python`, e.g. `mkdir -p data && dd if=/dev/zero of=data/big.bin bs=1m count=200` (Linux: `bs=1M`).
2. Change the Dockerfile so that it uses `COPY . .` instead of `COPY main.py .`, build it and watch the line `transferring context` in the output.
3. Remove `data/` from `.dockerignore`, build again and compare. Then put the line back and delete the dummy file.
4. Name three kinds of files that should **never** end up in an image.

### 4. A Dockerfile for your own project

Write a Dockerfile for your own project (frontend, backend or both). You can use `docker init` to generate a first draft, but read and understand every line of it.

Requirements:

- [ ] The image builds the application (if it needs a build step) and runs it.
- [ ] Dependencies are installed **before** the source code is copied, so code changes don't trigger a reinstall.
- [ ] Dependencies are installed from a lockfile (`package-lock.json` / `pnpm-lock.yaml` / pinned `requirements.txt` ...).
- [ ] There is a `.dockerignore` that excludes at least dependencies, build output, `.git` and local config/secrets such as `.env`.
- [ ] `EXPOSE` documents the port, and `CMD` uses the JSON form `["...", "..."]`.
- [ ] The image is tagged with a meaningful name and version, e.g. `myapp-backend:1.0`.

## Done when

- [ ] You can explain the results of the cache experiment in step 1.
- [ ] Your own project builds and runs with `docker build` + `docker run` and meets the requirements above.

## Questions

1. Why does the order of `COPY` and `RUN` instructions matter for build speed?
2. Your image is 1 GB. Name three things you could check or change.
3. The example pins its base image by digest (`python:3.15-slim@sha256:...`). What is the advantage over just `python:3.15-slim`, and what is the drawback?
