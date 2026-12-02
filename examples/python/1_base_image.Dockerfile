# Step 1: the simplest useful Dockerfile for this app.
#
# The base image is pinned by DIGEST (@sha256:...), not only by tag.
# A tag like "3.15-slim" is moved to a new image every time Python publishes a
# patch release; a digest always points to exactly the same bytes.
# -> reproducible builds, but you have to update the digest yourself.
FROM python:3.15-slim@sha256:08a4c22c92b79ec821a7ad49768480039ee5b7accac3955228e75366e30abc8e

WORKDIR /app

# Install dependencies FIRST and copy the code AFTERWARDS.
# Docker caches every layer: as long as requirements.txt does not change,
# the (slow) pip install layer is reused and only the COPY below is redone.
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy application code
COPY main.py .

# Documentation only: tells readers (and tools) which port the app listens on.
# It does NOT publish the port - that is what "docker run -p" does.
EXPOSE 8000

# Command to run the application
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]
