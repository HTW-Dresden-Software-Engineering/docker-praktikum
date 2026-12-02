# Task 1: Get to know Docker

## Learning goals

After this task you can

- explain the difference between an **image** and a **container**
- start, list, stop and remove containers
- make a port inside a container reachable from your machine

## Preparation

Install [Docker Desktop](https://docs.docker.com/get-docker/) (or Docker Engine on Linux) and check that it works:

```bash
docker version
docker run --rm hello-world
```

## Steps

1. Work through the first two parts of Docker's learning path [Get started with Docker containers](https://docs.docker.com/learn/paths/get-started-with-docker-containers/):
   - *What is a container?*
   - *Run your first container*

   Stop before *Keep data with volumes and bind mounts*. Volumes and Compose follow in [Task 5](../5/README.md).

2. Try it yourself with an nginx web server:

   ```bash
   docker run -d --name web -p 8080:80 nginx:stable-alpine
   ```

   - Open <http://localhost:8080>.
   - Find the container with `docker ps` and look at its output with `docker logs web`.
   - Open a shell inside the running container with `docker exec -it web sh`. Look around (`ls /usr/share/nginx/html`, `cat /etc/os-release`) and leave with `exit`.
   - Start a **second** container from the same image on port 8081. Change the start page in one of them, for example: `docker exec web sh -c 'echo Hello > /usr/share/nginx/html/index.html'`. Is the other container affected?
   - Stop and remove both containers. Then run `docker ps -a` and `docker images`. What is gone, and what is still there?

## Done when

- [ ] `docker run --rm hello-world` works on your machine.
- [ ] You can answer the questions below.

## Questions

1. What is the difference between an image and a container? How many containers can you start from one image?
2. In `-p 8080:80`, which number is the port on your machine and which is the port inside the container?
3. Your change to `index.html` was gone after removing the container. Why? Where would you have to store data so that it survives?
