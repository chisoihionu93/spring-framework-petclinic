# Microservice Modernization Plan — PetClinic

**Date:** 2026-04-09  
**Application:** Spring Framework PetClinic  
**Architecture Type:** 3-layer Spring MVC monolith (Java 17, Spring 7, XML config, JPA/JDBC/Spring Data JPA)

---

## 1. Executive Summary

The PetClinic monolith has four well-isolated domain boundaries already reflected in four repository interfaces and five Spring MVC controllers. These boundaries map directly to four independent microservices plus one API Gateway / Backend-for-Frontend (BFF). The extraction is low-risk because:

- No circular dependencies exist between domain objects.
- The `ClinicService` facade is the sole integration point — it acts as a natural anti-corruption layer during incremental extraction.
- Each repository interface has exactly one set of domain objects and one database table group.
- The existing three repository implementations (JDBC, JPA, Spring Data JPA) are already interchangeable, proving the boundaries are clean.

---

## 2. Current Architecture

```
Browser
  └── Spring MVC (JSP / JSTL)
        ├── OwnerController
        ├── PetController
        ├── VisitController
        └── VetController
              └── ClinicService (single facade)
                    ├── OwnerRepository → owners
                    ├── PetRepository   → pets, types
                    ├── VisitRepository → visits
                    └── VetRepository   → vets, specialties, vet_specialties
```

All four repositories share one JPA `EntityManagerFactory` and one database schema.

---

## 3. Proposed Microservice Architecture

```
Browser / Mobile Client
  └── api-gateway (BFF)
        ├── → owner-service  (REST)
        ├── → pet-service    (REST)
        ├── → visit-service  (REST)
        └── → vet-service    (REST)

Service dependencies (internal, synchronous REST):
  pet-service   → owner-service  (validate owner on pet create/update)
  visit-service → pet-service    (load pet on visit create)
```

---

## 4. Microservice Definitions

### 4.1 owner-service

| Property | Value |
|----------|-------|
| **Maven artifact** | `petclinic-owner-service` |
| **Port** | 8081 |
| **Domain entities** | `Owner`, `Person`, `BaseEntity` |
| **Database tables** | `owners` |
| **Migrated classes** | `Owner`, `OwnerController`, `OwnerRepository` (+ all 3 impls) |
| **REST endpoints** | `GET /owners`, `GET /owners/{id}`, `POST /owners`, `PUT /owners/{id}` |
| **Inbound dependencies** | none |
| **Outbound dependencies** | none |
| **Caching** | none required |
| **Tests to migrate** | `OwnerControllerTests`, `OwnerTests`, service-layer owner tests from `ClinicServiceJpaTests` |

**Sample REST API:**

```
GET  /owners?lastName=Davis
GET  /owners/{id}
POST /owners          body: { firstName, lastName, address, city, telephone }
PUT  /owners/{id}     body: { firstName, lastName, address, city, telephone }
```

---

### 4.2 pet-service

| Property | Value |
|----------|-------|
| **Maven artifact** | `petclinic-pet-service` |
| **Port** | 8082 |
| **Domain entities** | `Pet`, `PetType`, `NamedEntity`, `BaseEntity` |
| **Database tables** | `pets`, `types` |
| **Migrated classes** | `Pet`, `PetType`, `PetController`, `PetValidator`, `PetTypeFormatter`, `PetRepository` (+ all 3 impls) |
| **REST endpoints** | `GET /pet-types`, `GET /pets/{id}`, `POST /owners/{ownerId}/pets`, `PUT /owners/{ownerId}/pets/{petId}` |
| **Inbound dependencies** | api-gateway |
| **Outbound dependencies** | owner-service (`GET /owners/{ownerId}` — validate owner exists before saving pet) |
| **Caching** | none required (PetTypes are small ref data; can be cached with short TTL) |
| **Tests to migrate** | `PetControllerTests`, `PetTests`, `PetTypeFormatterTests`, pet subset of `ClinicServiceJpaTests` |

**Cross-service concern resolved:**  
`PetController.findOwner()` currently uses `@ModelAttribute` to load `Owner` via `ClinicService`. In the extracted service, this becomes an HTTP call to `owner-service`:

```java
// Before (monolith)
Owner owner = clinicService.findOwnerById(ownerId);

// After (microservice)
Owner owner = ownerServiceClient.getOwner(ownerId); // RestClient call
```

---

### 4.3 visit-service

| Property | Value |
|----------|-------|
| **Maven artifact** | `petclinic-visit-service` |
| **Port** | 8083 |
| **Domain entities** | `Visit`, `BaseEntity` |
| **Database tables** | `visits` |
| **Migrated classes** | `Visit`, `VisitController`, `VisitRepository` (+ all 3 impls) |
| **REST endpoints** | `GET /pets/{petId}/visits`, `POST /owners/{ownerId}/pets/{petId}/visits` |
| **Inbound dependencies** | api-gateway |
| **Outbound dependencies** | pet-service (`GET /pets/{petId}` — load pet before associating visit) |
| **Caching** | none |
| **Tests to migrate** | `VisitControllerTests`, visit subset of `ClinicServiceJpaTests` |

**Cross-service concern resolved:**  
`VisitController.loadPetWithVisit()` currently uses `@ModelAttribute` and calls `clinicService.findPetById()`. In the extracted service:

```java
// Before (monolith)
Pet pet = clinicService.findPetById(petId);

// After (microservice)
PetDto pet = petServiceClient.getPet(petId); // RestClient call
Visit visit = new Visit();
visit.setPetId(petId); // store FK only, not the full Pet object
```

---

### 4.4 vet-service

| Property | Value |
|----------|-------|
| **Maven artifact** | `petclinic-vet-service` |
| **Port** | 8084 |
| **Domain entities** | `Vet`, `Specialty`, `Vets`, `Person`, `BaseEntity`, `NamedEntity` |
| **Database tables** | `vets`, `specialties`, `vet_specialties` |
| **Migrated classes** | `Vet`, `Specialty`, `Vets`, `VetController`, `VetRepository` (+ all 3 impls) |
| **REST endpoints** | `GET /vets`, `GET /vets.json`, `GET /vets.xml` |
| **Inbound dependencies** | api-gateway |
| **Outbound dependencies** | none |
| **Caching** | Caffeine cache on `findVets()` — keep existing `@Cacheable("vets")` annotation; configure cache in service's `tools-config.xml` equivalent |
| **Tests to migrate** | `VetControllerTests`, `VetTests`, vet subset of `ClinicServiceJpaTests` |

This service is **fully independent** — the ideal first extraction target.

---

### 4.5 api-gateway (BFF)

| Property | Value |
|----------|-------|
| **Maven artifact** | `petclinic-api-gateway` |
| **Port** | 8080 |
| **Role** | Route browser requests; aggregate composite views; host JSP/static assets |
| **Migrated assets** | `src/main/webapp/WEB-INF/jsp/`, `src/main/webapp/resources/`, `src/main/resources/messages/` |
| **Owns** | No database tables |
| **Inbound dependencies** | Browser |
| **Outbound dependencies** | All four services |
| **Tests to migrate** | `CrashControllerTests`, end-to-end smoke tests |

**Composite view aggregation example (owner detail page):**

```java
// api-gateway aggregation
Owner owner = ownerServiceClient.getOwner(ownerId);
List<Pet> pets = petServiceClient.getPetsByOwner(ownerId);
for (Pet pet : pets) {
    List<Visit> visits = visitServiceClient.getVisitsByPet(pet.getId());
    pet.setVisits(visits);
}
model.put("owner", owner);
```

---

## 5. Database Ownership

| Service | Tables |
|---------|--------|
| owner-service | `owners` |
| pet-service | `pets`, `types` |
| visit-service | `visits` |
| vet-service | `vets`, `specialties`, `vet_specialties` |

**Database-level foreign keys removed.** Referential integrity enforced at the application layer by service-to-service HTTP validation before writes.

Each service initializes its own schema using the existing SQL scripts in `src/main/resources/db/<profile>/`, split per service scope.

---

## 6. Infrastructure Requirements

| Concern | Solution |
|---------|----------|
| Service discovery | Kubernetes DNS (preferred) or Spring Cloud Netflix Eureka |
| API routing | Spring Cloud Gateway or NGINX ingress at api-gateway |
| Distributed tracing | Micrometer Tracing + Zipkin |
| Configuration | Spring Cloud Config Server or Kubernetes ConfigMaps |
| Circuit breaking | Resilience4j `@CircuitBreaker` on service client calls |
| Security | JWT authentication at gateway; services trust gateway-issued tokens |
| Containerization | One `Dockerfile` per service module; `docker-compose.yml` for local dev |
| Caching | Caffeine in-process for vet-service; Redis optional for shared cache |

---

## 7. Extraction Sequence and Effort Estimate

| Phase | Service | Effort | Risk |
|-------|---------|--------|------|
| 1 | vet-service | Low (no cross-service calls) | Low |
| 2 | owner-service | Low (no cross-service calls) | Low |
| 3 | pet-service | Medium (calls owner-service) | Medium |
| 4 | visit-service | Medium (calls pet-service) | Medium |
| 5 | api-gateway | High (aggregation logic, JSP migration) | Medium |

---

## 8. Key Coupling Points Requiring Code Changes

### 8.1 `PetController.findOwner()` — @ModelAttribute
**Current:** Uses `ClinicService.findOwnerById()` (in-process JPA call).  
**After:** HTTP GET to owner-service. Must handle 404 gracefully to surface validation errors.

### 8.2 `VisitController.loadPetWithVisit()` — @ModelAttribute
**Current:** Uses `ClinicService.findPetById()` (in-process JPA call that loads `Pet` with cascaded `visits`).  
**After:** HTTP GET to pet-service. The `Visit.pet` field becomes a petId reference only; the full `Pet` object is not needed for persisting a visit.

### 8.3 Owner detail page — nested object graph
**Current:** JSP directly renders `owner.pets[*].visits[*]` via lazy/eager JPA loads.  
**After:** api-gateway assembles a composite DTO before rendering. The JSP remains unchanged but receives a pre-populated model object built from three service calls.

### 8.4 `@Cacheable("vets")` on `ClinicServiceImpl.findVets()`
**Current:** Cache lives in the monolith JVM, backed by `tools-config.xml` Caffeine config.  
**After:** Cache moves to vet-service's own application context. No other service writes to this cache.

### 8.5 Single `PetclinicInitializer` bootstraps all layers
**Current:** One `WebApplicationContext` wires all controllers, services, and repositories together.  
**After:** Each service has its own `WebApplicationContext`. The `SecurityWebApplicationInitializer` moves to api-gateway (or each service if per-service auth is required).

---

## 9. Docker Compose (Local Dev Target)

```yaml
services:
  owner-service:
    build: ./petclinic-owner-service
    ports: ["8081:8081"]

  pet-service:
    build: ./petclinic-pet-service
    ports: ["8082:8082"]
    environment:
      - OWNER_SERVICE_URL=http://owner-service:8081

  visit-service:
    build: ./petclinic-visit-service
    ports: ["8083:8083"]
    environment:
      - PET_SERVICE_URL=http://pet-service:8082

  vet-service:
    build: ./petclinic-vet-service
    ports: ["8084:8084"]

  api-gateway:
    build: ./petclinic-api-gateway
    ports: ["8080:8080"]
    environment:
      - OWNER_SERVICE_URL=http://owner-service:8081
      - PET_SERVICE_URL=http://pet-service:8082
      - VISIT_SERVICE_URL=http://visit-service:8083
      - VET_SERVICE_URL=http://vet-service:8084
```

---

## 10. Recommended Maven Multi-Module Layout

```
spring-framework-petclinic/          # root pom (parent)
├── petclinic-owner-service/         # owner-service module
├── petclinic-pet-service/           # pet-service module
├── petclinic-visit-service/         # visit-service module
├── petclinic-vet-service/           # vet-service module
├── petclinic-api-gateway/           # BFF / gateway module
└── petclinic-common/                # shared DTOs, base entities (optional)
```

A `petclinic-common` module can hold `BaseEntity`, `NamedEntity`, `Person` and shared DTO classes if services need to exchange typed objects. Alternatively each service defines its own local DTOs to avoid coupling through a shared library.
