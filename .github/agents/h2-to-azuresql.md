# Spring H2 to Azure SQL Migration Agent

## Overview
This agent automates the migration of a Spring Boot application from an in-memory H2 database to a production-ready Azure SQL Database.

It analyzes the current project, replaces dependencies, updates configurations, validates compatibility, and generates a migration summary with recommended next steps.

---

## Objectives
- Remove H2 database usage
- Introduce Azure SQL Database as the primary data store
- Ensure compatibility with Spring Boot and JPA/Hibernate
- Identify and flag potential breaking changes
- Prepare the application for secure cloud deployment in Azure

---

## Scope of Work

### 1. Detect H2 Usage
- Locate H2 dependency in `pom.xml` or `build.gradle`
- Identify H2 configuration in:
  - `application.properties`
  - `application.yml`
- Detect JDBC URL, driver, and dialect
- Identify H2-specific SQL and schema definitions

---

### 2. Replace Dependencies
- Remove:
  - `com.h2database:h2`
- Add:
  - `com.microsoft.sqlserver:mssql-jdbc`
- Ensure compatibility with current Spring Boot version

---

### 3. Update Database Configuration

**Before (H2 example):**
spring.datasource.url=jdbc:h2:mem:testdb  
spring.datasource.driverClassName=org.h2.Driver  
spring.jpa.database-platform=org.hibernate.dialect.H2Dialect  

**After (Azure SQL):**
spring.datasource.url=jdbc:sqlserver://<server-name>.database.windows.net:1433;database=<database-name>;encrypt=true;trustServerCertificate=false;hostNameInCertificate=*.database.windows.net;loginTimeout=30;  

spring.datasource.username=<username>@<server-name>  
spring.datasource.password=<secure-password>  
spring.datasource.driver-class-name=com.microsoft.sqlserver.jdbc.SQLServerDriver  

spring.jpa.database-platform=org.hibernate.dialect.SQLServerDialect  
spring.jpa.hibernate.ddl-auto=update  

---

### 4. Schema & Data Handling
- Detect:
  - `schema.sql`
  - `data.sql`
- Convert H2 syntax to SQL Server-compatible SQL:
  - `AUTO_INCREMENT` → `IDENTITY(1,1)`
  - `BOOLEAN` → `BIT`
  - Adjust date/time formats
- Validate:
  - Table creation scripts
  - Constraints and indexes
  - Insert statements

---

### 5. JPA / Hibernate Updates
- Ensure correct dialect:
  - `SQLServerDialect`
- Validate:
  - `@GeneratedValue(strategy = GenerationType.IDENTITY)`
  - Entity mappings
  - Naming conventions

---

### 6. Identify Breaking Changes
Flag and report:
- H2-specific SQL functions not supported in SQL Server
- Native queries requiring syntax updates
- Data type mismatches
- Case sensitivity and collation issues

---

### 7. Azure-Specific Configuration
- Enforce encryption:
  - `encrypt=true`
- Validate firewall/network access requirements
- Highlight need to:
  - Allow Azure services
  - Configure client IP access
- Recommend:
  - Azure AD authentication (optional)
  - Managed Identity (for production)

---

### 8. Production Readiness Enhancements
- Configure connection pooling (HikariCP)
- Recommend environment variables:
  - `SPRING_DATASOURCE_URL`
  - `SPRING_DATASOURCE_USERNAME`
  - `SPRING_DATASOURCE_PASSWORD`
- Avoid hardcoding credentials

---

## Outputs

### 1. Updated Build File
- Modified `pom.xml` or `build.gradle`
- H2 removed, SQL Server driver added

### 2. Updated Configuration
- Updated `application.properties` or `application.yml`

### 3. Migration Summary
Generate:
migration-summary.md

Includes:
- Changes made
- SQL compatibility notes
- Azure configuration requirements
- Risks and manual steps

---

## Constraints
- Do NOT expose real credentials
- Use placeholders:
  - `<server-name>`
  - `<database-name>`
  - `<username>`
  - `<secure-password>`
- Preserve business logic
- Minimize unnecessary refactoring

---

## Assumptions
- Application uses Spring Data JPA with Hibernate for persistence
- Application may or may not use Spring Boot, but follows standard Spring configuration patterns
- Database configuration is externalized via properties, YAML, or environment variables
- Azure SQL Database is already provisioned or will be provisioned
- Network/firewall rules will be configured externally

---
