# Ikizle sunucu imajı (GDD 05 §1, §4.3). Bağlam depo kökü:
#   docker build -f api/Dockerfile -t ikizle-api .

# 1) Dart engine: core kurallarını kullanan tek dosyalık program.
FROM dart:stable AS engine
WORKDIR /src
COPY pubspec.yaml pubspec.lock ./
COPY core/pubspec.yaml core/
COPY api/engine/pubspec.yaml api/engine/
RUN dart pub get
COPY core core
COPY api/engine api/engine
RUN mkdir -p /out && dart pub get --offline && dart compile exe api/engine/bin/engine.dart -o /out/engine

# 2) Spring Boot jar.
FROM eclipse-temurin:21-jdk AS api
WORKDIR /src/api
COPY api/gradlew api/settings.gradle api/build.gradle ./
COPY api/gradle gradle
RUN ./gradlew --no-daemon dependencies > /dev/null
COPY api/src src
RUN ./gradlew --no-daemon bootJar -x test && cp build/libs/api-0.0.1-SNAPSHOT.jar /out.jar

# 3) Çalışma imajı.
FROM eclipse-temurin:21-jre
RUN useradd --system --uid 10001 ikizle
WORKDIR /app
COPY --from=engine /out/engine /app/engine
COPY --from=api /out.jar /app/api.jar
USER ikizle
ENV IKIZLE_ENGINE_PATH=/app/engine
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "/app/api.jar"]
