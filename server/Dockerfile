# Ikizle sunucu imajı (GDD 05 §1, §4.3). Bağlam depo kökü:
#   docker build -f server/Dockerfile -t ikizle-server .

# 1) Dart engine: core kurallarını kullanan tek dosyalık program.
FROM dart:stable AS engine
WORKDIR /src
COPY pubspec.yaml pubspec.lock ./
COPY packages/core/pubspec.yaml packages/core/
COPY engine/pubspec.yaml engine/
RUN dart pub get
COPY packages/core packages/core
COPY engine engine
RUN mkdir -p /out && dart pub get --offline && dart compile exe engine/bin/engine.dart -o /out/engine

# 2) Spring Boot jar.
FROM eclipse-temurin:21-jdk AS server
WORKDIR /src/server
COPY server/gradlew server/settings.gradle server/build.gradle ./
COPY server/gradle gradle
RUN ./gradlew --no-daemon dependencies > /dev/null
COPY server/src src
RUN ./gradlew --no-daemon bootJar -x test && cp build/libs/server-0.0.1-SNAPSHOT.jar /out.jar

# 3) Çalışma imajı.
FROM eclipse-temurin:21-jre
RUN useradd --system --uid 10001 ikizle
WORKDIR /app
COPY --from=engine /out/engine /app/engine
COPY --from=server /out.jar /app/server.jar
USER ikizle
ENV IKIZLE_ENGINE_PATH=/app/engine
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "/app/server.jar"]
