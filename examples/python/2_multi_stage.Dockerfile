# Step 2: multi-stage build.
#
# One Dockerfile, several stages. Each FROM starts a new stage; the image you
# get is the LAST stage (or the one chosen with --target).
#
#   docker build -f 2_multi_stage.Dockerfile -t backend .                 # final image, without test tools
#   docker build -f 2_multi_stage.Dockerfile --target test -t backend:test .   # runs the unit tests
#
# Note: BuildKit only builds stages the target depends on. The "runtime" stage
# does not depend on "test", so a normal build SKIPS the tests. Use --target test
# (e.g. in CI) to run them.

# ---- base: runtime dependencies + code (shared by the other stages) ----
FROM python:3.15-slim@sha256:08a4c22c92b79ec821a7ad49768480039ee5b7accac3955228e75366e30abc8e AS base
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY main.py .

# ---- test: adds pytest & co. and runs the tests during the build ----
FROM base AS test
COPY requirements-dev.txt .
RUN pip install --no-cache-dir -r requirements-dev.txt
COPY unit_tests.py .
RUN python -m pytest -q unit_tests.py

# ---- runtime: what actually ships. No test tools, no test files. ----
FROM base AS runtime
EXPOSE 8000
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]
