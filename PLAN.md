# Microservice Decomposition Plan

Date: 2026-04-09
Workspace: c:\Users\mihionu\spring-framework-petclinic

## Goal
Decompose the Spring Framework PetClinic monolith into independently deployable microservices aligned with its domain boundaries.

## Scope
- Identify domain boundaries from the existing monolith structure.
- Define four candidate microservices and one API Gateway / BFF.
- Map each microservice to its owned entities, repositories, controllers, and database tables.
- Describe cross-service dependencies and how to resolve them via REST calls.
- Specify communication patterns, data ownership, and infrastructure concerns.
- Produce a detailed extraction plan with sequenced migration steps.
- Document results in `RESULTS.md` and `reports/microservice-modernization-plan.md`.

## Domain Analysis

The monolith exposes a single `ClinicService` facade aggregating four repositories:
- `OwnerRepository`  → owners table
- `PetRepository`    → pets, types tables
- `VisitRepository`  → visits table
- `VetRepository`    → vets, specialties, vet_specialties tables

Four distinct bounded contexts emerge:

| Context            | Core Responsibility                            |
|--------------------|------------------------------------------------|
| Customer / Owner   | Pet owner registration, search, profile        |
| Pet Management     | Pet CRUD, pet type reference data              |
| Visit / Scheduling | Clinical visit records per pet                 |
| Vet Directory      | Veterinarian profiles and specialties          |

A fifth concern — the JSP-based web frontend — acts as a Backend-for-Frontend (BFF).

## Microservice Candidates

### 1. owner-service
- Owns: Owner entity, `owners` table
- Controllers extracted: OwnerController
- Repository: OwnerRepository
- Dependencies: none (leaf service)

### 2. pet-service
- Owns: Pet entity, PetType entity, `pets` table, `types` table
- Controllers extracted: PetController
- Repository: PetRepository
- Dependencies: owner-service (validate owner via HTTP GET `/owners/{id}`)

### 3. visit-service
- Owns: Visit entity, `visits` table
- Controllers extracted: VisitController
- Repository: VisitRepository
- Dependencies: pet-service (load Pet via HTTP GET `/pets/{id}`)

### 4. vet-service
- Owns: Vet, Specialty entities; `vets`, `specialties`, `vet_specialties` tables
- Controllers extracted: VetController
- Repository: VetRepository
- Dependencies: none (independent; Caffeine cache stays in-service)

### 5. api-gateway (BFF)
- Owns: JSP views, static assets, i18n bundles, routing
- Role: Routes browser requests; aggregates composite views (owner + pets + visits)
- Dependencies: all four services above

## Sequenced Extraction Steps

### Phase 1 — vet-service (no inbound dependencies)
1. Create `vet-service/` Maven module.
2. Move Vet, Specialty, Vets model classes, VetRepository, VetController.
3. Expose `/vets`, `/vets.json`, `/vets.xml` REST endpoints.
4. Move Caffeine cache for `findVets()` into the new service.
5. Replace `ClinicServiceImpl.findVets()` in monolith with HTTP call to vet-service.

### Phase 2 — owner-service
1. Create `owner-service/` Maven module.
2. Move Owner model, OwnerRepository, OwnerController.
3. Expose CRUD + search REST endpoints.
4. Replace owner calls in monolith with HTTP client calls.

### Phase 3 — pet-service
1. Create `pet-service/` Maven module.
2. Move Pet, PetType model, PetRepository, PetController, PetValidator, PetTypeFormatter.
3. Add HTTP client call to owner-service for owner validation.
4. Replace pet calls in monolith with HTTP client calls.

### Phase 4 — visit-service
1. Create `visit-service/` Maven module.
2. Move Visit model, VisitRepository, VisitController.
3. Add HTTP client call to pet-service for pet lookup.
4. Replace visit calls in monolith with HTTP client calls.

### Phase 5 — api-gateway / BFF
1. Create `api-gateway/` module using Spring Cloud Gateway or Spring MVC with `RestClient`.
2. Migrate JSP views, static resources, i18n bundles.
3. Implement composite aggregation for owner detail view (owner + pets + visits).
4. Decommission `ClinicService` facade from the monolith.

## Validation Plan
1. Each phase must pass its unit and integration tests before the next phase begins.
2. Integration test each service in isolation using embedded H2 or HSQLDB.
3. System test the full stack using Docker Compose.

## Risks and Mitigations
| Risk | Mitigation |
|------|------------|
| PetController loads Owner via `@ModelAttribute` | Replace with HTTP call; propagate ownerId via path |
| VisitController calls `findPetById()` before visit creation | Replace with HTTP call to pet-service |
| Transactions span multiple entities in ClinicServiceImpl | Use eventual consistency or Saga pattern for cross-service writes |
| JSP views access deeply nested object graphs | API Gateway assembles composite DTOs before rendering |
| Vet list cache lives in monolith JVM | Cache moves to vet-service exclusively |
