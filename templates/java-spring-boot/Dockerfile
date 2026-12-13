# Template: Spring Boot with Maven
# A starting point, not a finished solution. Adapt every line marked with TODO.
# For Gradle, see README.md.
#
#   docker build -t myapp-backend:1.0 .
#   docker run --rm -p 8080:8080 myapp-backend:1.0

# ---- build: JDK + Maven ----
FROM eclipse-temurin:25-jdk AS build
WORKDIR /app

# Maven wrapper and pom.xml first: dependencies stay cached until pom.xml changes
COPY mvnw pom.xml ./
COPY .mvn/ .mvn/
RUN chmod +x mvnw && ./mvnw -B -q dependency:go-offline

COPY src/ src/
# Tests are skipped here; run them in a separate stage or in CI (see README.md)
RUN ./mvnw -B -q package -DskipTests \
    && cp target/*.jar app.jar

# ---- runtime: only the JRE and the jar ----
FROM eclipse-temurin:25-jre

WORKDIR /app
RUN useradd --uid 10001 --no-create-home --shell /usr/sbin/nologin appuser
COPY --from=build /app/app.jar app.jar
USER appuser

# Let the JVM size its heap from the container's memory limit
ENV JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=75"

# TODO: OCI labels - GHCR links the package to your repository and shows
# description and license on the package page (see tasks 4 and 6).
# LABEL org.opencontainers.image.title="myapp-backend" \
#       org.opencontainers.image.source="https://github.com/<github-user>/<repository>" \
#       org.opencontainers.image.description="Backend of my project" \
#       org.opencontainers.image.licenses="MIT"

EXPOSE 8080

# TODO: add a HEALTHCHECK (see README.md: Spring Boot Actuator + an available tool)

ENTRYPOINT ["java", "-jar", "app.jar"]
