#!/bin/sh
# Translates Docker ENV variables into JVM system properties for Spring.
# datasource-config.xml is configured with system-properties-mode="OVERRIDE",
# so -D flags set via CATALINA_OPTS will take precedence over
# the values baked into data-access.properties at build time.
export CATALINA_OPTS="\
  -Djdbc.driverClassName=${JDBC_DRIVER:-com.microsoft.sqlserver.jdbc.SQLServerDriver} \
  -Djdbc.url=${JDBC_URL:-jdbc:sqlserver://server-name.database.windows.net:1433;database=database-name;encrypt=true;trustServerCertificate=false;hostNameInCertificate=*.database.windows.net;loginTimeout=30;} \
  -Djdbc.username=${JDBC_USERNAME:-} \
  -Djdbc.password=${JDBC_PASSWORD:-} \
  -Djdbc.connectionProperties=${JDBC_CONNECTION_PROPERTIES:-} \
  -Djpa.database=${JPA_DATABASE:-SQL_SERVER} \
  -Ddb.script=${DB_SCRIPT:-sqlserver}"

exec /opt/tomcat/bin/catalina.sh run
