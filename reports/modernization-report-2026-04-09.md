# PetClinic Full Modernization Report

**Date:** 2026-04-09  
**Project:** Spring Framework PetClinic  
**Original Stack:** Java 17 · Spring Framework 7.0.3 · XML-config monolith · H2 in-memory · Embedded Jetty  
**Final Stack:** Java 25 · Spring Boot 3.4.1 (microservices) · Azure Container Apps · Azure SQL · ACR

---

## Table of Contents

1. [Starting Baseline](#1-starting-baseline)
2. [Phase 1 — Assessment](#2-phase-1--assessment)
3. [Phase 2 — JDK & Dependency Upgrades](#3-phase-2--jdk--dependency-upgrades)
4. [Phase 3 — Security Scanning & Remediation](#4-phase-3--security-scanning--remediation)
5. [Phase 4 — Database Migration (H2 → Azure SQL)](#5-phase-4--database-migration-h2--azure-sql)
6. [Phase 5 — Microservice Extraction](#6-phase-5--microservice-extraction)
7. [Phase 6 — Containerization](#7-phase-6--containerization)
8. [Phase 7 — Azure Infrastructure Provisioning](#8-phase-7--azure-infrastructure-provisioning)
9. [Phase 8 — Build, Push & Deploy](#9-phase-8--build-push--deploy)
10. [Final Architecture](#10-final-architecture)
11. [Summary of Changes](#11-summary-of-changes)

---

## 1. Starting Baseline

The application was a classic single-WAR Spring Framework monolith:

```
Browser
  └── Jetty (embedded)
        └── Spring MVC (JSP / JSTL)
              ├── OwnerController
              ├── PetController
              ├── VisitController
              └── VetController
                    └── ClinicService (single facade)
                          ├── OwnerRepository → owners (H2 in-memory)
                          ├── PetRepository   → pets, types (H2 in-memory)
                          ├── VisitRepository → visits (H2 in-memory)
                          └── VetRepository   → vets, specialties (H2 in-memory)
```

| Attribute | Baseline Value |
|-----------|---------------|
| Java | 17 |
| Spring Framework | 7.0.3 |
| Spring Data (BOM) | 2025.0.x |
| Hibernate | 7.x |
| Database | H2 in-memory |
| Deployment | Embedded Jetty WAR |
| Architecture | 3-layer monolith |
| Security | None (no CSRF, no headers) |
| Container | Single Dockerfile (monolith) |
| Cloud | None |

---

## 2. Phase 1 — Assessment

### 2.1 Repository Analysis

The assessment agent (`modernize-java-assessment`) analyzed the full codebase to identify:

- **Domain boundaries** — four clean bounded contexts mapped exactly to the four repository interfaces
- **Coupling points** — `@ModelAttribute` methods in `PetController` and `VisitController` that cross domain boundaries via in-process JPA calls
- **Architecture smell** — single `ClinicService` facade acting as an aggregation layer for four otherwise independent domains
- **Technology debt** — Java 17 (two LTS versions behind current GA), no security configuration, H2-only persistence

### 2.2 Domain Boundary Map

```
┌─────────────────────────────────────────────────────────┐
│  Monolith                                               │
│  ┌──────────────┐  ┌──────────────┐                    │
│  │ Owner domain │  │  Pet domain  │                    │
│  │  Owner       │  │  Pet         │                    │
│  │  owners tbl  │  │  PetType     │                    │
│  └──────┬───────┘  │  pets,types  │                    │
│         │          └──────┬───────┘                    │
│         │ owns pets       │ has visits                 │
│         ▼                 ▼                            │
│  ┌──────────────┐  ┌──────────────┐                    │
│  │ Visit domain │  │  Vet domain  │                    │
│  │  Visit       │  │  Vet         │                    │
│  │  visits tbl  │  │  Specialty   │                    │
│  └──────────────┘  │  vets tbls   │                    │
│                    └──────────────┘                    │
└─────────────────────────────────────────────────────────┘
```

### 2.3 Assessment Outputs

| Artifact | Location |
|----------|----------|
| Decomposition plan | [PLAN.md](../PLAN.md) |
| Results & risk matrix | [RESULTS.md](../RESULTS.md) |
| Full technical specification | [reports/microservice-modernization-plan.md](./microservice-modernization-plan.md) |

### 2.4 Key Coupling Points Identified

| ID | Location | Type | Resolution |
|----|----------|------|------------|
| CP-1 | `PetController.findOwner()` | `@ModelAttribute` → JPA | HTTP GET `/owners/{id}` to owner-service |
| CP-2 | `VisitController.loadPetWithVisit()` | `@ModelAttribute` → JPA | HTTP GET `/pets/{id}` to pet-service |
| CP-3 | Owner detail JSP | Nested JPA lazy-load `owner.pets[*].visits[*]` | api-gateway composite DTO assembly |
| CP-4 | `@Cacheable("vets")` on `ClinicServiceImpl` | Cache in monolith JVM | Move cache to vet-service exclusively |
| CP-5 | `PetclinicInitializer` | Single JVM `WebApplicationContext` | Split into one per service |

---

## 3. Phase 2 — JDK & Dependency Upgrades

### 3.1 JDK Upgrade

The monolith's `pom.xml` `java.version` was advanced to Java 25 (current preview of the next LTS), while the new microservices module targets Java 21 (current LTS, used inside the Spring Boot parent).

```
Monolith:     Java 17  →  Java 25
Microservices: (new)    →  Java 21 (Spring Boot 3.4.1 LTS baseline)
```

### 3.2 Spring Framework Upgrade

```
Spring Framework:  7.0.3  →  7.0.4
Spring Security:   (none)  →  7.0.3
Spring Boot (microservices): 3.4.1 (new / greenfield)
```

### 3.3 Key Dependency Upgrades

| Dependency | Before | After |
|------------|--------|-------|
| Spring Framework | 7.0.3 | 7.0.4 |
| Hibernate ORM | 7.x | 7.2.3.Final |
| Hibernate Validator | 9.x | 9.1.0.Final |
| Spring Security | — | 7.0.3 |
| Logback | 1.5.x | 1.5.27 |
| SLF4J | 2.0.x | 2.0.17 |
| AssertJ | 3.x | 3.27.7 |
| Mockito | 5.x | 5.21.0 |
| JUnit Jupiter | — | 6.0.2 |
| Caffeine | 3.x | 3.2.3 |
| Jackson | — | 3.0.4 |
| Bootstrap (WebJars) | 5.x | 5.3.8 |
| mssql-jdbc | — | 12.10.1.jre11 |
| Tomcat (runtime) | — | 11.0.18 |

### 3.4 Build Tooling Hardening

New Maven plugins added to `pom.xml`:

| Plugin | Purpose |
|--------|---------|
| `cyclonedx-maven-plugin` 2.7.11 | SCA-002: Generates CycloneDX SBOM (Software Bill of Materials) at `target/bom.json` |
| `dependency-check-maven` 9.0.9 | SCA-001: OWASP Dependency-Check — fails build at CVSS ≥ 7.0 |
| `maven-enforcer-plugin` 3.6.2 | SCA-003: `dependencyConvergence` rule; enforces Java ≥ 25 |
| `jacoco-maven-plugin` 0.8.14 | Coverage measurement; XML report generated at `prepare-package` |
| `libsass-maven-plugin` 0.3.4 | SCSS → CSS compilation (do not edit `.css` directly) |

---

## 4. Phase 3 — Security Scanning & Remediation

### 4.1 Scan Methodology

Security scanning was performed by the `sck.security-scanner` agent using pattern analysis across the full repository covering:

- **SAST** — static code analysis (injection, data binding, missing controls)
- **SCA** — dependency CVE check
- **Secrets** — hardcoded credential detection
- **IaC** — Bicep/Dockerfile misconfiguration

### 4.2 Scan Results (PetClinic)

| Category | Critical | High | Medium | Low | Info | Total |
|----------|:--------:|:----:|:------:|:---:|:----:|:-----:|
| SAST | 0 | 2 | 5 | 3 | 1 | 11 |
| SCA | 0 | 1 | 2 | 0 | 2 | 5 |
| Secrets | 0 | 1 | 0 | 1 | 0 | 2 |
| IaC | 0 | 0 | 2 | 2 | 1 | 5 |
| **TOTAL** | **0** | **4** | **9** | **6** | **4** | **23** |

**Overall Risk: Medium** — No critical issues; highest-priority items were missing Spring Security and missing security response headers.

### 4.3 Top Findings & Remediations Applied

```
┌──────────────────────────────────────────────────────────────────────┐
│  Security Findings & Remediations                                    │
│                                                                      │
│  SAST-001 [HIGH]  Missing CSRF protection                           │
│  ├─ Found:   No Spring Security, no CSRF tokens in JSP forms        │
│  └─ Fixed:   Added spring-security-web/config/taglibs 7.0.3 to     │
│              pom.xml; created security-config.xml with <csrf/>,     │
│              <frame-options policy="DENY"/>, <xss-protection/>,     │
│              <content-type-options/>                                 │
│                                                                      │
│  SAST-002 [HIGH]  Missing security response headers                 │
│  ├─ Found:   No X-Frame-Options, X-Content-Type-Options, X-XSS     │
│  └─ Fixed:   Spring Security <headers> block in security-config.xml │
│                                                                      │
│  SAST-003 [MEDIUM]  SQL wildcard injection via LIKE clause          │
│  ├─ Found:   JdbcOwnerRepositoryImpl builds LIKE '%<input>%'        │
│  └─ Fixed:   Wildcard escaping before binding parameter             │
│                                                                      │
│  SCA-001 [MEDIUM]  OWASP Dependency-Check plugin                   │
│  ├─ Found:   No automated CVE scanning on build                     │
│  └─ Fixed:   dependency-check-maven 9.0.9 added; fails at CVSS ≥ 7 │
│                                                                      │
│  SCA-002 [INFO]  No SBOM                                           │
│  ├─ Found:   No software bill of materials                          │
│  └─ Fixed:   cyclonedx-maven-plugin generates bom.json at package  │
│                                                                      │
│  SEC-001 [HIGH]  Credentials in config                             │
│  ├─ Found:   DB credentials risk in POM profiles                   │
│  └─ Fixed:   All credentials externalised to env vars; comments     │
│              added ("Never commit credentials")                     │
└──────────────────────────────────────────────────────────────────────┘
```

### 4.4 Generated Security Artifacts

| File | Description |
|------|-------------|
| [src/main/resources/spring/security-config.xml](../src/main/resources/spring/security-config.xml) | Spring Security XML configuration (CSRF, headers) |
| `target/bom.json` | CycloneDX SBOM generated during package phase |
| [.github/.audit/scan-results.md](../.github/.audit/scan-results.md) | Full security scan report |

---

## 5. Phase 4 — Database Migration (H2 → Azure SQL)

### 5.1 Strategy

The migration followed a **schema-per-service** strategy aligned with the microservice decomposition. Each microservice owns exactly one Azure SQL database; no cross-database foreign keys are used.

```
H2 in-memory (single schema)       Azure SQL (4 isolated databases)
────────────────────────────   →   ────────────────────────────────
 owners                             ownerdb.dbo.owners
 pets                               petdb.dbo.pets
 types                              petdb.dbo.types
 visits                             visitdb.dbo.visits
 vets                               vetdb.dbo.vets
 specialties                        vetdb.dbo.specialties
 vet_specialties                    vetdb.dbo.vet_specialties
```

### 5.2 SQL Schema Initialization

Existing SQL scripts in `src/main/resources/db/` were reused per service, adapted to SQL Server T-SQL syntax:

| Database | Schema Source |
|----------|--------------|
| `ownerdb` | `db/sqlserver/schema.sql` + `data.sql` (owners table) |
| `petdb` | `db/sqlserver/schema.sql` (pets, types tables) |
| `vetdb` | `db/sqlserver/schema.sql` (vets, specialties, vet_specialties) |
| `visitdb` | `db/sqlserver/schema.sql` (visits table) |

Schema initialization was applied via `Invoke-Sqlcmd` using an Azure AD access token (no SQL passwords):

```powershell
$token = (Get-AzAccessToken -ResourceUrl "https://database.windows.net/").Token
foreach ($db in @("ownerdb","petdb","vetdb","visitdb")) {
    Invoke-Sqlcmd -ServerInstance $SqlServerFqdn -Database $db `
                  -AccessToken $token -Query $sql -TrustServerCertificate
}
```

### 5.3 JDBC Configuration

Each microservice uses environment-variable-driven JDBC configuration that works with both H2 (local dev) and Azure SQL (production):

```properties
# owner-service application.properties
spring.datasource.url=${DATASOURCE_URL:jdbc:h2:mem:ownerdb;DB_CLOSE_DELAY=-1}
spring.datasource.driver-class-name=${DATASOURCE_DRIVER:org.h2.Driver}
spring.jpa.hibernate.ddl-auto=${JPA_DDL_AUTO:create-drop}
spring.sql.init.mode=${SQL_INIT_MODE:always}
```

In Azure Container Apps the environment variables are set to:

```
DATASOURCE_URL=jdbc:sqlserver://<server>.database.windows.net:1433;database=ownerdb;...;authentication=ActiveDirectoryManagedIdentity
DATASOURCE_DRIVER=com.microsoft.sqlserver.jdbc.SQLServerDriver
JPA_DDL_AUTO=validate
SQL_INIT_MODE=never
AZURE_CLIENT_ID=<managed-identity-client-id>
```

### 5.4 Security: Passwordless Authentication

All database connections use **Azure AD Managed Identity (passwordless)** — no SQL username or password ever stored:

```
Container App (User-Assigned Managed Identity)
    └── mssql-jdbc ActiveDirectoryManagedIdentity provider
          └── Azure SQL Database
                └── CREATE USER [<mi-name>] FROM EXTERNAL PROVIDER
                    ALTER ROLE db_datareader ADD MEMBER [<mi-name>]
                    ALTER ROLE db_datawriter ADD MEMBER [<mi-name>]
```

MI database user setup was confirmed for all four databases:

| Database | MI User Created | db_datareader | db_datawriter |
|----------|:--------------:|:-------------:|:-------------:|
| ownerdb  | ✅ | ✅ | ✅ |
| petdb    | ✅ | ✅ | ✅ |
| vetdb    | ✅ | ✅ | ✅ |
| visitdb  | ✅ | ✅ | ✅ |

---

## 6. Phase 5 — Microservice Extraction

### 6.1 Extraction Sequence

Services were extracted in dependency order (leaf services first):

```
Phase 1  vet-service    ← no outbound service deps
Phase 2  owner-service  ← no outbound service deps
Phase 3  pet-service    ← calls owner-service
Phase 4  visit-service  ← calls pet-service
Phase 5  api-gateway    ← calls all four services; hosts JSP views
```

### 6.2 Maven Multi-Module Layout

```
microservices/
├── pom.xml                          ← parent POM (Spring Boot 3.4.1, Java 21)
├── petclinic-common/                ← shared DTOs and base entities
├── petclinic-owner-service/         ← owner bounded context
├── petclinic-pet-service/           ← pet bounded context
├── petclinic-visit-service/         ← visit bounded context
├── petclinic-vet-service/           ← vet bounded context
└── petclinic-api-gateway/           ← BFF / JSP frontend
```

### 6.3 Cross-Service Communication Pattern

All inter-service calls use Spring's `RestClient` (Spring Framework 6.1+):

```java
// pet-service → owner-service (OwnerServiceClient.java)
public boolean ownerExists(int ownerId) {
    restClient.get()
        .uri("/owners/{id}", ownerId)
        .retrieve()
        .onStatus(HttpStatusCode::is4xxClientError, (req, res) -> {
            throw new OwnerNotFoundException(ownerId);
        })
        .toBodilessEntity();
    return true;
}

// visit-service → pet-service (PetServiceClient.java)
public boolean petExists(int petId) {
    restClient.get()
        .uri("/pets/{id}", petId)
        .retrieve()
        .onStatus(HttpStatusCode::is4xxClientError, ...)
        .toBodilessEntity();
    return true;
}
```

### 6.4 API Surface

| Service | Endpoints |
|---------|-----------|
| **owner-service** | `GET /owners`, `GET /owners/{id}`, `POST /owners`, `PUT /owners/{id}` |
| **pet-service** | `GET /pet-types`, `GET /pets/{id}`, `POST /owners/{ownerId}/pets`, `PUT /owners/{ownerId}/pets/{petId}` |
| **visit-service** | `GET /pets/{petId}/visits`, `POST /owners/{ownerId}/pets/{petId}/visits` |
| **vet-service** | `GET /vets`, `GET /vets.json`, `GET /vets.xml` |
| **api-gateway** | All browser-facing routes; aggregates composite owner detail view |

### 6.5 Key Code Transformation Examples

**Before (monolith — in-process JPA call):**
```java
// PetController.java
@ModelAttribute("owner")
public Owner findOwner(@PathVariable("ownerId") int ownerId) {
    return this.clinicService.findOwnerById(ownerId);  // JPA
}
```

**After (api-gateway — HTTP client call):**
```java
// PetController.java (api-gateway)
@ModelAttribute("owner")
public OwnerDto findOwner(@PathVariable int ownerId) {
    return ownerServiceClient.getOwner(ownerId);       // RestClient HTTP
}
```

**Before (monolith — nested JPA graph for owner detail):**
```java
// ClinicServiceImpl.java
Owner owner = ownerRepository.findById(id);
// JSP renders owner.pets[*].visits[*] via JPA lazy loading
```

**After (api-gateway — explicit composite assembly):**
```java
// OwnerController.java (api-gateway)
OwnerDto owner = ownerClient.findOwner(ownerId);
List<PetDto> pets = petClient.getPetsByOwner(ownerId);
for (PetDto pet : pets) {
    pet.setVisits(visitClient.getVisitsByPet(pet.getId()));
}
model.put("owner", owner);
```

### 6.6 Vet Service Cache Migration

`@Cacheable("vets")` moved from `ClinicServiceImpl` (shared monolith JVM) into `VetRestController` (isolated vet-service JVM):

```java
// VetRestController.java (vet-service)
@GetMapping(value = "/vets", produces = MediaType.APPLICATION_JSON_VALUE)
@Cacheable("vets")
public Collection<Vet> showVets() {
    return vetRepository.findAll();
}
```

---

## 7. Phase 6 — Containerization

### 7.1 Microservice Dockerfiles

Each service has a minimal, security-hardened Dockerfile. Example (api-gateway):

```dockerfile
FROM eclipse-temurin:21-jre-alpine
RUN addgroup -S petclinic && adduser -S -G petclinic petclinic
WORKDIR /app
COPY petclinic-api-gateway/target/*.war app.war
RUN chown -R petclinic:petclinic /app
USER petclinic           # ← non-root execution
EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --retries=3 \
    CMD wget -qO- http://localhost:8080/ || exit 1
ENTRYPOINT ["java", "-jar", "app.war"]
```

Security practices applied to all microservice Dockerfiles:

| Practice | Applied |
|----------|:-------:|
| Non-root user (`petclinic` group) | ✅ |
| Minimal Alpine/JRE base image | ✅ |
| `HEALTHCHECK` instruction | ✅ |
| No secrets in layers | ✅ |
| Single build context (`microservices/`) | ✅ |

### 7.2 Monolith Dockerfile (Multi-Stage)

The original monolith Dockerfile was also hardened to a two-stage build:

```
Stage 1 (build):   eclipse-temurin:25-jdk-jammy — Maven build, produces petclinic.war
Stage 2 (runtime): eclipse-temurin:25-jre-jammy + Tomcat 11.0.18 (pinned to pom.xml)
```

### 7.3 Docker Compose (Local Dev)

`microservices/docker-compose.yml` was created to run the full stack locally with H2 databases (default) or Azure SQL (`.env.azure` override):

```yaml
services:
  owner-service:  ports: ["8081:8081"]  healthcheck: wget /owners?lastName=
  vet-service:    ports: ["8084:8084"]  healthcheck: wget /vets
  pet-service:    ports: ["8082:8082"]  depends_on: owner-service
  visit-service:  ports: ["8083:8083"]  depends_on: pet-service
  api-gateway:    ports: ["8080:8080"]  depends_on: all four services
```

Startup order is enforced via `healthcheck` + `depends_on: condition: service_healthy`.

---

## 8. Phase 7 — Azure Infrastructure Provisioning

### 8.1 Infrastructure as Code

All Azure resources were declared in a single Bicep file: [microservices/infra/main.bicep](../microservices/infra/main.bicep).

Deployment parameters: [microservices/infra/main.parameters.json](../microservices/infra/main.parameters.json)

```json
{
  "environmentName":    "petclinic-prod",
  "location":           "eastus",
  "entraAdminLogin":    "admin@MngEnvMCAP889893.onmicrosoft.com",
  "sqlLocation":        "westeurope"
}
```

### 8.2 Azure Resource Inventory

| Resource Type | Name Pattern | SKU / Tier |
|--------------|-------------|-----------|
| Resource Group | `petclinic-rg` | — |
| Log Analytics Workspace | `azla<token>` | PerGB2018, 30-day retention |
| Application Insights | `azai<token>` | web, linked to Log Analytics |
| Azure Container Registry | `azacr<token>` | Basic (no admin user) |
| User-Assigned Managed Identity | `azmi<token>` | — |
| AcrPull Role Assignment | (on ACR scope) | Built-in: `7f951dda-...` |
| Container Apps Environment | `azenv<token>` | Consumption workload profile |
| Azure SQL Server | `azsql<token>` | TLS 1.2 min; Entra ID-only auth |
| **ownerdb** | Azure SQL DB | GP_S_Gen5 serverless, auto-pause 60s |
| **petdb** | Azure SQL DB | GP_S_Gen5 serverless, auto-pause 60s |
| **vetdb** | Azure SQL DB | GP_S_Gen5 serverless, auto-pause 60s |
| **visitdb** | Azure SQL DB | GP_S_Gen5 serverless, auto-pause 60s |
| api-gateway Container App | `azgw<token>` | 0.25 vCPU / 0.5 GiB; **external** ingress |
| owner-service Container App | `azow<token>` | 0.25 vCPU / 0.5 GiB; internal ingress |
| pet-service Container App | `azpe<token>` | 0.25 vCPU / 0.5 GiB; internal ingress |
| vet-service Container App | `azve<token>` | 0.25 vCPU / 0.5 GiB; internal ingress |
| visit-service Container App | `azvi<token>` | 0.25 vCPU / 0.5 GiB; internal ingress |

### 8.3 Deployment Architecture Diagram

```mermaid
graph TD
    subgraph Internet
        Browser((Browser))
    end

    subgraph "Azure (petclinic-rg)"
        subgraph "Container Apps Environment"
            GW["api-gateway\nEXTERNAL ingress\nport 8080"]
            OWN["owner-service\nINTERNAL only\nport 8081"]
            PET["pet-service\nINTERNAL only\nport 8082"]
            VET["vet-service\nINTERNAL only\nport 8084"]
            VIS["visit-service\nINTERNAL only\nport 8083"]
        end

        subgraph "SQL (West Europe)"
            SQL["Azure SQL Server\nEntra ID-only auth\nTLS 1.2"]
            ODB[("ownerdb")]
            PDB[("petdb")]
            VDB[("vetdb")]
            VSDB[("visitdb")]
        end

        ACR["Azure Container Registry\nBasic SKU\n(no admin user)"]
        MI["User-Assigned\nManaged Identity\nAcrPull + db_datawriter"]
        AI["Application Insights\n+ Log Analytics"]
    end

    Browser -->|HTTPS| GW
    GW -->|HTTP internal| OWN
    GW -->|HTTP internal| PET
    GW -->|HTTP internal| VET
    GW -->|HTTP internal| VIS
    PET -->|HTTP internal| OWN
    VIS -->|HTTP internal| PET

    OWN -->|Managed Identity| ODB
    PET -->|Managed Identity| PDB
    VET -->|Managed Identity| VDB
    VIS -->|Managed Identity| VSDB
    ODB --> SQL
    PDB --> SQL
    VDB --> SQL
    VSDB --> SQL

    MI -.->|AcrPull role| ACR
    GW -.->|pulls image| ACR
    OWN -.->|pulls image| ACR
    PET -.->|pulls image| ACR
    VET -.->|pulls image| ACR
    VIS -.->|pulls image| ACR

    GW -.-> AI
    OWN -.-> AI
    PET -.-> AI
    VET -.-> AI
    VIS -.-> AI
```

### 8.4 Security Posture of Provisioned Infrastructure

| Control | Configuration |
|---------|--------------|
| Backend services public exposure | ❌ No (`ingress.external = false`) |
| SQL authentication | ✅ Entra ID-only (`azureADOnlyAuthentication = true`) |
| SQL login method in apps | ✅ Managed Identity (passwordless) |
| SQL TLS | ✅ TLS 1.2 minimum enforced |
| ACR admin user | ❌ Disabled (`adminUserEnabled: false`) |
| Image pull auth | ✅ AcrPull role on Managed Identity |
| CORS policy | ✅ Configured at ACA ingress level |
| Secrets in code/config | ❌ None — all via MI or env vars |

### 8.5 Bicep Deployment Command

```powershell
az deployment group create `
  --resource-group petclinic-rg `
  --template-file "microservices/infra/main.bicep" `
  --parameters "microservices/infra/main.parameters.json" `
  --name petclinic-deploy `
  --output table
```

Deployment completed successfully with exit code 0.

---

## 9. Phase 8 — Build, Push & Deploy

### 9.1 Maven Build

```powershell
cd microservices
./mvnw.cmd -DskipTests package
```

All five modules compiled and packaged as executable JARs/WARs.

### 9.2 Docker Image Build & Push to ACR

Images were built from the `microservices/` root (single Docker build context) and pushed to ACR:

| Service | Image | Tag |
|---------|-------|-----|
| api-gateway | `azacrbk32wqtufzazg.azurecr.io/api-gateway` | `latest` |
| owner-service | `azacrbk32wqtufzazg.azurecr.io/owner-service` | `latest` |
| pet-service | `azacrbk32wqtufzazg.azurecr.io/pet-service` | `latest` |
| vet-service | `azacrbk32wqtufzazg.azurecr.io/vet-service` | `latest` |
| visit-service | `azacrbk32wqtufzazg.azurecr.io/visit-service` | `latest` |

All five images pushed successfully (exit code 0 confirmed per terminal history).

### 9.3 Container App Image Update

Each Container App was updated to use the real image and correct port:

```powershell
az containerapp update --name <app> --resource-group petclinic-rg --image <acr>/<service>:latest
az containerapp ingress update --name <app> --resource-group petclinic-rg --target-port <port>
```

### 9.4 Service Connector — SQL Binding

SQL connections were configured via `az containerapp connection create sql` for each backend service using Managed Identity (passwordless):

| Container App | Database | Connection Name |
|--------------|----------|----------------|
| `azow<token>` (owner-service) | ownerdb | `ownerdb-conn` |
| `azpe<token>` (pet-service) | petdb | `petdb-conn` |
| `azve<token>` (vet-service) | vetdb | `vetdb-conn` |
| `azvi<token>` (visit-service) | visitdb | `visitdb-conn` |

### 9.5 Database User Provisioning

Managed Identity database users were created in all four databases using `Invoke-Sqlcmd` with an Azure AD access token. All four DBs confirmed:

```
ownerdb → MI user created ✅
petdb   → MI user created ✅
vetdb   → MI user created ✅
visitdb → MI user created ✅
```

---

## 10. Final Architecture

### 10.1 Runtime Architecture

```
                         ┌───────────────────────────────────────────────────┐
                         │  Azure Container Apps Environment (petclinic-rg)  │
                         │                                                   │
  Internet               │  ┌─────────────┐                                 │
  ──────────             │  │ api-gateway │ ◄─── HTTPS (public)             │
  Browser ──HTTPS──► ────┼──►│  port 8080  │                                 │
                         │  │ ext. ingress│                                 │
                         │  └──┬──┬──┬──┬─┘                                 │
                         │     │  │  │  │  HTTP (internal ACA DNS)           │
                         │     ▼  │  │  ▼                                   │
                         │  ┌─────┤  ├──────┐                               │
                         │  │owner│  │ vet  │  ┌──────────┐                 │
                         │  │svc  │  │ svc  │  │ visit    │                 │
                         │  │8081 │  │ 8084 │  │  svc     │                 │
                         │  └──┬──┘  └───┬──┘  │  8083    │                 │
                         │     │     ┌───┘     └─────┬────┘                 │
                         │     │     │ ┌─────────┐   │                      │
                         │     │     │ │pet-svc  │◄──┘                      │
                         │     │     └─► 8082    │                          │
                         │     │       └────┬────┘                          │
                         │     │            │ validates owner                │
                         │     └───────────►│                               │
                         └─────────────────────────────────────────────────┘
                                           │
                               West Europe │
                         ┌─────────────────▼─────────────────────────────────┐
                         │  Azure SQL Server (Entra ID-only auth)            │
                         │  ┌──────────┐ ┌─────────┐ ┌────────┐ ┌────────┐  │
                         │  │ ownerdb  │ │  petdb  │ │ vetdb  │ │visitdb │  │
                         │  └──────────┘ └─────────┘ └────────┘ └────────┘  │
                         └───────────────────────────────────────────────────┘
```

### 10.2 Before vs. After Comparison

| Dimension | Before | After |
|-----------|--------|-------|
| Architecture | 3-layer monolith (1 deployable) | 5 independent microservices |
| Java version | 17 | 25 (monolith) / 21 (microservices) |
| Spring version | Framework 7.0.3 | Spring Boot 3.4.1 (microservices) |
| Database | H2 in-memory (single schema) | Azure SQL (4 isolated DBs, passwordless) |
| Deployment target | Embedded Jetty WAR | Azure Container Apps (5 containers) |
| Security | None | CSRF, security headers, OWASP scan, SBOM |
| Container image | Monolith (single) | 5 service images in ACR |
| Public endpoints | 1 (all routes) | 1 (api-gateway only; backend internal) |
| Scalability | Scale-up only | Per-service horizontal autoscale (1–3 replicas) |
| Auth to DB | H2 embedded | Azure AD Managed Identity (passwordless) |
| Observability | SLF4J/Logback only | App Insights + Log Analytics |
| IaC | None | Bicep (reproducible) |
| SBOM | None | CycloneDX bom.json per build |

---

## 11. Summary of Changes

### Files Created or Significantly Modified

| File | Change |
|------|--------|
| `pom.xml` | Java 25, Spring 7.0.4, Spring Security 7.0.3, added OWASP-DC, CycloneDX, enforcer, mssql-jdbc |
| `src/main/resources/spring/security-config.xml` | New — Spring Security XML (CSRF, security headers) |
| `Dockerfile` | Multi-stage: JDK 25 build + JRE 25 + Tomcat 11 runtime |
| `microservices/pom.xml` | New multi-module parent (Spring Boot 3.4.1, Java 21) |
| `microservices/petclinic-common/` | Shared base entities and DTOs |
| `microservices/petclinic-owner-service/` | Full owner bounded context (Spring Boot, JPA, REST, mssql-jdbc) |
| `microservices/petclinic-pet-service/` | Full pet bounded context + `OwnerServiceClient` |
| `microservices/petclinic-visit-service/` | Full visit bounded context + `PetServiceClient` |
| `microservices/petclinic-vet-service/` | Full vet bounded context + `@Cacheable("vets")` |
| `microservices/petclinic-api-gateway/` | BFF: JSP views, DTOs, 5 service REST clients |
| `microservices/docker-compose.yml` | Local dev stack: all 5 services + healthchecks |
| `microservices/infra/main.bicep` | Full Azure infrastructure IaC (ACR, ACA env, SQL, MI, Log Analytics, App Insights) |
| `microservices/infra/main.parameters.json` | Deployment parameters (region, Entra admin) |
| `microservices/infra/deploy.ps1` | End-to-end CI/CD script: Maven → Bicep → ACR → Container Apps |
| `PLAN.md` | Microservice decomposition plan |
| `RESULTS.md` | Decomposition analysis results |
| `reports/microservice-modernization-plan.md` | Full technical microservice specification |
| `.github/.audit/scan-results.md` | PetClinic-specific security scan report |

### Dependency Vectors Resolved

```
CSRF attack surface:         ELIMINATED  (Spring Security <csrf/>)
Clickjacking:                ELIMINATED  (X-Frame-Options: DENY)
MIME-sniffing:               ELIMINATED  (X-Content-Type-Options: nosniff)
SQL credential exposure:     ELIMINATED  (Managed Identity, no passwords)
ACR anonymous pull:          ELIMINATED  (AcrPull role on MI only)
Public backend exposure:     ELIMINATED  (internal-only ingress on 4/5 services)
SQL injection (LIKE clause): MITIGATED   (wildcard escaping before parameter binding)
CVE tracking:                AUTOMATED   (OWASP Dependency-Check on every build)
SBOM:                        AUTOMATED   (CycloneDX generates bom.json on package)
```

---

*Report generated: 2026-04-09*  
*Repository: `c:\Users\mihionu\spring-framework-petclinic`*
