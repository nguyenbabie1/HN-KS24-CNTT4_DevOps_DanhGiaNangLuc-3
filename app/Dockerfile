FROM gradle:8.10.2-jdk17 AS build
WORKDIR /workspace
COPY build.gradle settings.gradle ./
COPY src ./src
RUN gradle --no-daemon bootJar

FROM bellsoft/liberica-openjre-alpine-musl:17
WORKDIR /app
COPY --from=build /workspace/build/libs/shoplite.jar ./shoplite.jar
USER 1001
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "/app/shoplite.jar"]
