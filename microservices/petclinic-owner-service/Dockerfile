# Build context: microservices/ root directory
FROM eclipse-temurin:21-jre-alpine
RUN addgroup -S petclinic && adduser -S -G petclinic petclinic
WORKDIR /app
COPY petclinic-owner-service/target/*.jar app.jar
RUN chown -R petclinic:petclinic /app
USER petclinic
EXPOSE 8081
HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --retries=3 CMD wget -qO- http://localhost:8081/owners?lastName= || exit 1
ENTRYPOINT ["java", "-jar", "app.jar"]
