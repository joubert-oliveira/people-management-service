# Etapa de build: compila o jar com o wrapper do Gradle.
FROM amazoncorretto:21-alpine AS build
WORKDIR /workspace

# Dependências primeiro, para aproveitar o cache de camadas do Docker.
COPY gradlew settings.gradle.kts build.gradle.kts ./
COPY gradle gradle
RUN chmod +x gradlew && ./gradlew --no-daemon dependencies > /dev/null

COPY src src
RUN ./gradlew --no-daemon bootJar

# Etapa de execução: imagem enxuta (Alpine) só com o Java e o jar, rodando sem root.
FROM amazoncorretto:21-alpine
WORKDIR /app
RUN addgroup -S app && adduser -S app -G app
COPY --from=build /workspace/build/libs/app.jar app.jar
USER app
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "/app/app.jar"]
