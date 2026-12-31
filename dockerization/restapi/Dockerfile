# Stage 1: Build (Maven 3.9 + JDK 21, sem depender de mvnw)
FROM maven:3.9-eclipse-temurin-21-alpine AS builder
WORKDIR /build

# Aproveita cache de camadas para dependências Maven
COPY pom.xml .
RUN mvn dependency:go-offline -B

# Compila e empacota o WAR executável do Spring Boot
COPY src ./src
RUN mvn package -DskipTests -B

# Stage 2: Runtime (apenas JRE 21 leve, sem JDK nem código-fonte)
FROM eclipse-temurin:21-jre-alpine
WORKDIR /app

# Usuário não-root para reduzir superfície de ataque
RUN addgroup -S appgroup && adduser -S appuser -G appgroup \
    && mkdir -p /app/uploads && chown -R appuser:appgroup /app

COPY --from=builder --chown=appuser:appgroup /build/target/*.jar /app/app.jar

USER appuser
EXPOSE 8080

ENTRYPOINT ["java", "-jar", "/app/app.jar"]
