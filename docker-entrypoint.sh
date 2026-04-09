#!/bin/sh
# Translates Docker ENV variables into JVM system properties for Spring.
# datasource-config.xml is configured with system-properties-mode="OVERRIDE",
# so -D flags set via CATALINA_OPTS will take precedence over
# the values baked into data-access.properties at build time.
export CATALINA_OPTS="\
  -Djdbc.driverClassName=${JDBC_DRIVER:-org.h2.Driver} \
  -Djdbc.url=${JDBC_URL:-jdbc:h2:mem:petclinic} \
  -Djdbc.username=${JDBC_USERNAME:-sa} \
  -Djdbc.password=${JDBC_PASSWORD:-} \
  -Djpa.database=${JPA_DATABASE:-H2} \
  -Ddb.script=${DB_SCRIPT:-h2}"

exec /opt/tomcat/bin/catalina.sh run
