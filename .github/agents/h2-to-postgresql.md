# Spring H2 to PostgreSQL Migration Agent

## Overview
This agent automates the migration of a Spring Boot application from an in-memory H2 database to a production-ready PostgreSQL database.

It analyzes the current project, replaces dependencies, updates configurations, validates compatibility, and generates a migration summary with recommended next steps.

---

## Objectives
- Remove H2 database usage
- Introduce PostgreSQL as the primary database
- Ensure compatibility with Spring Boot and JPA/Hibernate
- Identify and flag potential breaking changes
- Prepare the application for production deployment

---

## Scope of Work

### 1. Detect H2 Usage
- Locate H2 dependency in `pom.xml` or `build.gradle`
- Identify H2 configuration in:
  - `application.properties`
  - `application.yml`
- Detect JDBC URL, driver, and dialect
- Identify any H2-specific SQL or schema definitions

---

### 2. Replace Dependencies
- Remove:
  - `com.h2database:h2`
- Add:
  - `org.postgresql:postgresql`
- Ensure compatibility with current Spring Boot version

---

### 3. Update Database Configuration
Replace H2 configuration with PostgreSQL:

**Before (H2 example):**
spring.datasource.url=jdbc:h2:mem:testdb
spring.datasource.driverClassName=org.h2.Driver
spring.jpa.database-platform=org.hibernate.dialect.H2Dialect

**After (PostgreSQL):**
spring.datasource.url=jdbc:postgresql://localhost:5432/mydb
spring.datasource.username=postgres
spring.datasource.password=<secure-password>
spring.datasource.driver-class-name=org.postgresql.Driver

spring.jpa.database-platform=org.hibernate.dialect.PostgreSQLDialect
spring.jpa.hibernate.ddl-auto=update

---

### 4. Schema & Data Handling
- Detect:
  - `schema.sql`
  - `data.sql`
- Convert H2 syntax to PostgreSQL-compatible SQL:
  - `AUTO_INCREMENT` → `SERIAL` or `BIGSERIAL`
  - `BOOLEAN` differences
  - Function incompatibilities

- Validate:
  - Table creation scripts
  - Insert statements
  - Constraints and indexes

---

### 5. JPA / Hibernate Updates
- Ensure correct dialect:
  - `PostgreSQLDialect`
- Validate:
  - `@GeneratedValue` strategies
  - Naming strategies
  - Entity mappings

---

### 6. Identify Breaking Changes
Flag and report:
- H2-specific SQL functions not supported in PostgreSQL
- Native queries that may fail
- Data type mismatches
- Case sensitivity issues

---

### 7. Production Readiness Enhancements
- Configure connection pooling (HikariCP)
- Recommend environment variables for credentials:
  - `SPRING_DATASOURCE_URL`
  - `SPRING_DATASOURCE_USERNAME`
  - `SPRING_DATASOURCE_PASSWORD`
- Avoid hardcoding sensitive values

---

### 8. Cloud Readiness (Optional Enhancement)
- Recommend:
  - Azure Database for PostgreSQL
- Ensure:
  - Externalized configuration
  - Compatibility with containerized deployments

---

## Outputs

### 1. Updated Build File
- Modified `pom.xml` or `build.gradle`
- H2 removed, PostgreSQL added

### 2. Updated Configuration
- Updated `application.properties` or `application.yml`

### 3. Migration Summary
Generate:
migration-summary.md

Includes:
- Changes made
- Compatibility notes
- Risks
- Manual steps required

---

## Constraints
- Do NOT expose real credentials
- Use placeholders:
  - username: `postgres`
  - password: `<secure-password>`
- Preserve existing business logic
- Minimize unnecessary refactoring

---

## Assumptions
- Application uses Spring Boot with JPA/Hibernate
- Database schema is either auto-generated or defined via SQL files
- PostgreSQL instance will be provisioned separately

---

## Success Criteria
- Application builds successfully
- Application starts with PostgreSQL configuration
- No runtime failures due to database incompatibility
- Migration summary clearly documents all changes and risks

---

## Example Migration Summary Output

# Migration Summary

## Changes
- Replaced H2 with PostgreSQL
- Updated datasource configuration
- Updated Hibernate dialect

## Risks
- Native queries may require manual updates
- Schema differences between H2 and PostgreSQL

## Next Steps
- Provision PostgreSQL database
- Run integration tests
- Validate application behavior

---

## Agent Behavior
This agent should operate autonomously and:
- Analyze before making changes
- Apply minimal but effective updates
- Provide clear explanations of all modifications
- Highlight uncertainties instead of making unsafe assumptions

---

## End State
A Spring Boot application that:
- No longer depends on H2
- Uses PostgreSQL reliably
- Is ready for production or cloud deployment

