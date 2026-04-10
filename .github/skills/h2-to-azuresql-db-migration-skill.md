# Spring JPA to Azure SQL Migration Skill

## Purpose
This skill ensures consistent, repeatable execution of database migrations from an in-memory H2 database to Azure SQL Database for applications using Spring Data JPA and Hibernate.

It standardizes how the migration agent analyzes, executes, and validates changes across different Spring-based architectures.

---

## Supported Architectures
- Spring Boot applications
- Traditional Spring (non-Boot) applications
- Any Java application using:
  - Spring Data JPA
  - Hibernate ORM

---

## Execution Workflow

### Step 1: Analyze (Plan Phase)
Scan the repository and generate a migration plan.

#### Actions:
- Detect:
  - H2 dependencies
  - JDBC configuration
  - Hibernate dialect settings
- Identify:
  - `schema.sql`, `data.sql`
  - Entity classes and ID strategies
  - H2-specific SQL usage

#### Output:
- Generate:
  PLAN.md

#### Requirements:
- Include:
  - Files to be modified
  - Dependency changes
  - Configuration updates
  - Azure SQL assumptions
  - SQL compatibility risks

Do NOT modify any files during this phase

---

### Step 2: Execute (Migration Phase)

Perform the migration defined in PLAN.md.

#### Actions:

1. Dependency Migration
- Remove:
  - `com.h2database:h2`
- Add:
  - `com.microsoft.sqlserver:mssql-jdbc`

---

2. Configuration Update

Update datasource configuration for Azure SQL:

spring.datasource.url=jdbc:sqlserver://<server-name>.database.windows.net:1433;database=<database-name>;encrypt=true;trustServerCertificate=false;hostNameInCertificate=*.database.windows.net;loginTimeout=30;

spring.datasource.username=<username>@<server-name>
spring.datasource.password=<secure-password>
spring.datasource.driver-class-name=com.microsoft.sqlserver.jdbc.SQLServerDriver

---

3. Hibernate Alignment
- Set dialect:
  org.hibernate.dialect.SQLServerDialect
- Validate:
  - GenerationType.IDENTITY
  - Entity mappings

---

4. SQL Conversion
Convert H2 syntax to SQL Server:

- AUTO_INCREMENT → IDENTITY(1,1)
- BOOLEAN → BIT
- Adjust date/time formats

Flag incompatible SQL instead of guessing

---

### Step 3: Azure Readiness

Ensure application is compatible with Azure SQL:

#### Requirements:
- Enforce encryption:
  encrypt=true
- Highlight:
  - Firewall rules
  - Client IP access
- Recommend:
  - Environment variables for credentials
  - Azure AD / Managed Identity (optional)

---

### Step 4: Results (Reporting Phase)

Generate:
RESULTS.md

#### Must Include:
- Summary of changes
- Files modified
- Before vs After snippets
- Azure-specific configuration notes
- Risks and manual steps

---

### Step 5: Validate

Perform checks:
- No H2 dependencies remain
- SQL Server driver is configured
- Hibernate dialect is correct
- Configuration is Azure-compatible

---

## Output Requirements

The workflow MUST always produce:

1. PLAN.md (before execution)
2. Updated code/configuration files
3. RESULTS.md (after execution)

---

## Guardrails

- Never skip PLAN.md
- Never apply changes without analysis
- Never expose real credentials
- Use placeholders:
  - <server-name>
  - <database-name>
  - <username>
  - <secure-password>

---

## Behavior Rules

- Deterministic and structured execution
- Minimal, safe changes only
- Flag risks instead of making assumptions
- Preserve business logic

---

## Success Criteria

A successful run includes:

- Clear PLAN.md
- Accurate dependency + config migration
- Azure SQL-compatible configuration
- No remaining H2 references
- Detailed RESULTS.md

---

## End State

An application that:

- Uses Azure SQL Database instead of H2
- Is compatible with Spring Data JPA and Hibernate
- Is ready for secure, production deployment in Azure
- Includes a full audit trail (PLAN + RESULTS)

