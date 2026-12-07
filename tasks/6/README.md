# Task 6: Working with registries

## Learning goals

After this task you can

- choose meaningful tags and explain the difference between a **tag** and a **digest**
- push images to a registry and pull them on another machine
- build images that run on both **amd64** and **arm64** machines

Background reading: [Share your image on Docker Hub](https://docs.docker.com/learn/content/share-your-image-on-docker-hub/).

## Steps

### 1. Choose a registry and log in

Use either

- **Docker Hub**: image names look like `<docker-hub-user>/<image>:<tag>`. Log in with `docker login`.
- **GitHub Container Registry (GHCR)**: image names look like `ghcr.io/<github-user>/<image>:<tag>`, and must be **lowercase**. Create a [personal access token (classic)](https://github.com/settings/tokens) with the scope `write:packages` and log in:

  ```bash
  echo <token> | docker login ghcr.io -u <github-user> --password-stdin
  ```

  New packages on GHCR are **private**. To let others pull your image, open the package on GitHub → *Package settings* → *Change visibility* → *Public*.

### 2. Push the example app with Compose

The image names in `examples/docker-compose.yml` use the variables `IMAGE_PREFIX` and `TAG`:

```bash
cd examples
export IMAGE_PREFIX=ghcr.io/<github-user>     # or: <docker-hub-user>
export TAG=1.0
docker compose build
docker compose push
```

Check in the web interface of your registry that both images have arrived.

On GHCR, open the package page: thanks to the label `org.opencontainers.image.source` (Task 4) it is linked to your repository. If it isn't, check that the label points to your fork and rebuild.

### 3. Tags and digests

1. Push the same image again under a second tag, `latest`: `docker tag $IMAGE_PREFIX/fastapi-example:1.0 $IMAGE_PREFIX/fastapi-example:latest`, then push.
2. Run `docker buildx imagetools inspect $IMAGE_PREFIX/fastapi-example:1.0` and the same for `:latest`. Compare the digests (`sha256:...`).
3. Change something in the backend, build and push it as `1.1`, and **also** as `latest`. Which digest does `latest` point to now?
4. Pull the old version by digest: `docker pull $IMAGE_PREFIX/fastapi-example@sha256:<digest of 1.0>`.

### 4. Run it on a different machine

Ask a fellow student to pull and run your images. Give them only the image names, not your code.

- Does it work? If your colleague gets the error `no matching manifest for linux/amd64` or `exec format error`, you probably built on an Apple Silicon Mac (**arm64**) and they use an Intel/AMD machine (**amd64**), or the other way round. Check with `docker image inspect <image> --format '{{.Architecture}}'`.
- Build for both platforms and push again:

  ```bash
  docker buildx build --platform linux/amd64,linux/arm64 \
    -t $IMAGE_PREFIX/fastapi-example:1.1 -f python/3_production.Dockerfile --push python
  ```

  If Docker says that multi-platform builds are not supported for the docker driver, create a builder first with `docker buildx create --use`, or enable the *containerd image store* in Docker Desktop.

  Run `docker buildx imagetools inspect` again. What has changed?

### 5. Your own project

- [ ] The images of your project are in a registry with a meaningful version tag (not only `latest`).
- [ ] They are available for `linux/amd64` and `linux/arm64`.
- [ ] Someone else ran them successfully on their machine, using only `docker pull` / `docker compose` and the image names.

### 6. Extra: automate it

Write a GitHub Actions workflow that builds your images and pushes them to GHCR whenever you push a Git tag like `v1.2.0`. Look at the actions `docker/login-action`, `docker/setup-buildx-action`, `docker/metadata-action` and `docker/build-push-action`. Inside a workflow you can log in to GHCR with the built-in `GITHUB_TOKEN`, so you don't need a personal access token.

## Done when

- [ ] Your images can be pulled from a registry by someone else and run on their machine.
- [ ] You can explain the results of the tag/digest experiment in step 3.

## Questions

1. Why is it risky to deploy `myapp:latest` in production? What should you use instead?
2. What is the difference between a tag and a digest? Which of the two can change?
3. Why does an image built on an Apple Silicon Mac not necessarily run on a classmate's Windows laptop?
