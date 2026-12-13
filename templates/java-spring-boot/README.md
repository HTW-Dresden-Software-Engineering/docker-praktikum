# Vorlage: Spring Boot

## Ansatz

Ein **Multi-Stage-Build** kompiliert die Anwendung mit JDK und Maven-Wrapper zu einem ausführbaren JAR. Das finale Image enthält nur die Java-Laufzeitumgebung (JRE) und dieses JAR; JDK, Maven und der lokale Maven-Cache bleiben in der Build-Stage.

## Anpassen

- **Datenbank:** Spring Boot liest Umgebungsvariablen direkt als Properties (Relaxed Binding). In Compose genügt daher z. B.:

  ```yaml
  environment:
    SPRING_DATASOURCE_URL: jdbc:postgresql://db:5432/app
    SPRING_DATASOURCE_USERNAME: app
  ```

  Das Passwort aus einer Secret-Datei lesen Sie über `spring.config.import=optional:configtree:/run/secrets/`: Dann steht der Inhalt von `/run/secrets/db_password` als Property `db_password` zur Verfügung, z. B. `spring.datasource.password=${db_password}`.

- **Healthcheck:** Mit `spring-boot-starter-actuator` stellt die Anwendung `/actuator/health` bereit. Das JRE-Image enthält weder `curl` noch `wget`. Sie können `curl` in der Runtime-Stage installieren (`RUN apt-get update && apt-get install -y --no-install-recommends curl && rm -rf /var/lib/apt/lists/*`) und dann `HEALTHCHECK CMD curl -fsS http://127.0.0.1:8080/actuator/health || exit 1` verwenden.

## Variante: Gradle

```dockerfile
FROM eclipse-temurin:25-jdk AS build
WORKDIR /app
COPY gradlew settings.gradle* build.gradle* ./
COPY gradle/ gradle/
RUN chmod +x gradlew && ./gradlew --no-daemon dependencies
COPY src/ src/
RUN ./gradlew --no-daemon bootJar -x test \
    && cp build/libs/*.jar app.jar
```

Achten Sie darauf, dass Gradle nur ein JAR in `build/libs` erzeugt (ggf. das zusätzliche `-plain.jar` mit `jar { enabled = false }` abschalten).

## Tests

Tests benötigen oft eine Datenbank und laufen deshalb hier nicht im Build. Möglichkeiten: eine eigene Stage `test` (`RUN ./mvnw -B test`, siehe [Aufgabe 4](../../tasks/4/README.md)) für Tests ohne externe Abhängigkeiten, oder die Tests in der CI ausführen.

## Stolpersteine

- **Windows:** Hat `mvnw` Windows-Zeilenenden (CRLF), bricht der Build mit `/bin/sh^M: bad interpreter` ab. Legen Sie eine `.gitattributes` mit `mvnw text eol=lf` an.
- Das erste Bauen dauert lange, weil Maven alle Abhängigkeiten herunterlädt. Dank der Reihenfolge (erst `pom.xml`, dann `src/`) passiert das nur, wenn sich `pom.xml` ändert.
- Ohne `MaxRAMPercentage` nutzt die JVM standardmäßig nur einen kleinen Teil des verfügbaren Speichers. Setzen Sie in Compose ein Speicherlimit; die JVM richtet sich danach.
