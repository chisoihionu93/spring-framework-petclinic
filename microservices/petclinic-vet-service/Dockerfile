# Build context: microservices/ root directory
# Run `./mvnw -pl petclinic-common,petclinic-vet-service -am -DskipTests package` first
FROM eclipse-temurin:21-jre-alpine
RUN addgroup -S petclinic && adduser -S -G petclinic petclinic
WORKDIR /app
COPY petclinic-vet-service/target/*.jar app.jar
RUN chown -R petclinic:petclinic /app
USER petclinic
EXPOSE 8084
HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --retries=3 CMD wget -qO- http://localhost:8084/vets || exit 1
ENTRYPOINT ["java", "-jar", "app.jar"]
