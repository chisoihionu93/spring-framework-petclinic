# =============================================================================
# Spring Framework PetClinic — Multi-stage Dockerfile
#
# Build  stage : Maven + JDK 25 (eclipse-temurin)
# Runtime stage: JRE 25 (eclipse-temurin) + Apache Tomcat 11
#
# Tomcat 11.0.x implements Servlet 6.1 (Jakarta EE 11) which matches the
# servlet-api version declared in pom.xml.
#
# Usage (default Azure SQL profile):
#   docker build -t petclinic:latest .
#
#   Microsoft Entra ID auth (ActiveDirectoryDefault):
#   docker run -p 8080:8080 \
#     -e JDBC_URL="jdbc:sqlserver://<server-name>.database.windows.net:1433;database=<database-name>;encrypt=true;trustServerCertificate=false;hostNameInCertificate=*.database.windows.net;loginTimeout=30;authentication=ActiveDirectoryDefault;" \
#     -e JDBC_CONNECTION_PROPERTIES="" \
#     -e JPA_DATABASE=SQL_SERVER \
#     -e DB_SCRIPT=sqlserver \
#     petclinic:latest
#
#   Access token auth:
#   docker run -p 8080:8080 \
#     -e JDBC_URL="jdbc:sqlserver://<server-name>.database.windows.net:1433;database=<database-name>;encrypt=true;trustServerCertificate=false;hostNameInCertificate=*.database.windows.net;loginTimeout=30;" \
#     -e JDBC_CONNECTION_PROPERTIES="accessToken=<azure-ad-access-token>" \
#     -e JPA_DATABASE=SQL_SERVER \
#     -e DB_SCRIPT=sqlserver \
#     petclinic:latest
#
# Usage with external MySQL:
#   docker run -p 8080:8080 \
#     -e JDBC_DRIVER=com.mysql.cj.jdbc.Driver \
#     -e JDBC_URL=jdbc:mysql://db:3306/petclinic \
#     -e JDBC_USERNAME=petclinic \
#     -e JDBC_PASSWORD=petclinic \
#     -e JPA_DATABASE=MYSQL \
#     -e DB_SCRIPT=mysql \
#     petclinic:latest
# =============================================================================

# ---------------------------------------------------------------------------
# Stage 1: Build
# ---------------------------------------------------------------------------
FROM eclipse-temurin:25-jdk-jammy AS builder

WORKDIR /workspace

# Copy Maven wrapper files before source code for better layer caching.
# Dependency downloads are cached as long as pom.xml does not change.
COPY .mvn/ .mvn/
COPY mvnw pom.xml ./

# Normalize Windows CRLF line endings and mark the wrapper executable.
RUN sed -i 's/\r$//' mvnw && chmod +x mvnw

# Pre-fetch all Maven dependencies (cached layer).
RUN ./mvnw dependency:go-offline -q

# Copy the full source tree and build the WAR.
# The default AzureSQL profile is active.
COPY src/ src/
RUN ./mvnw package -DskipTests -q

# ---------------------------------------------------------------------------
# Stage 2: Runtime
# ---------------------------------------------------------------------------
FROM eclipse-temurin:25-jre-jammy

# Install Tomcat 11.  The version is pinned to match the tomcat.version
# property in pom.xml so the container runtime matches the build expectation.
ARG TOMCAT_VERSION=11.0.18

RUN apt-get update \
    && apt-get install -y --no-install-recommends curl \
    && curl -fsSL \
         "https://archive.apache.org/dist/tomcat/tomcat-11/v${TOMCAT_VERSION}/bin/apache-tomcat-${TOMCAT_VERSION}.tar.gz" \
       | tar -xz -C /opt \
    && mv /opt/apache-tomcat-${TOMCAT_VERSION} /opt/tomcat \
    && rm -rf /opt/tomcat/webapps/* /opt/tomcat/webapps.dist \
    && rm -rf /var/lib/apt/lists/*
    # curl is intentionally retained for the HEALTHCHECK instruction below.

# Deploy WAR at the root context path (/).
COPY --from=builder /workspace/target/petclinic.war /opt/tomcat/webapps/ROOT.war

# ---------------------------------------------------------------------------
# Runtime configuration via environment variables
#
# Spring's datasource-config.xml sets system-properties-mode="OVERRIDE", so
# JVM system properties (-D flags in CATALINA_OPTS) override the classpath
# properties file.  The entrypoint script maps the env vars below to -D flags.
#
# Defaults target Azure SQL placeholders. Override these values at runtime.
# ---------------------------------------------------------------------------
ENV JDBC_DRIVER=com.microsoft.sqlserver.jdbc.SQLServerDriver \
    JDBC_URL="jdbc:sqlserver://<server-name>.database.windows.net:1433;database=<database-name>;encrypt=true;trustServerCertificate=false;hostNameInCertificate=*.database.windows.net;loginTimeout=30;" \
    JDBC_USERNAME="" \
    JDBC_PASSWORD="" \
    JDBC_CONNECTION_PROPERTIES="" \
    JPA_DATABASE=SQL_SERVER \
    DB_SCRIPT=sqlserver

# Entrypoint script sets CATALINA_OPTS from the env vars above.
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN sed -i 's/\r$//' /usr/local/bin/docker-entrypoint.sh \
    && chmod +x /usr/local/bin/docker-entrypoint.sh

# Security: dedicated non-root user owns all Tomcat files.
RUN groupadd -r petclinic \
    && useradd -r -g petclinic -d /opt/tomcat petclinic \
    && chown -R petclinic:petclinic /opt/tomcat

USER petclinic

EXPOSE 8080

# IAC-005: Health check so orchestrators can detect application failures.
# Curl is installed in the runtime stage above (apt-get install curl).
HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --retries=3 \
    CMD curl -f http://localhost:8080/ || exit 1

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
