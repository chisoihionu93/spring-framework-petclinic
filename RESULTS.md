# Microservice Decomposition Results

Date: 2026-04-09
Workspace: c:\Users\mihionu\spring-framework-petclinic

## Summary

Analysis of the PetClinic monolith identified four clean domain boundaries, each mapping to an independent microservice, plus one API Gateway / BFF. The extraction plan is documented in full detail in `reports/microservice-modernization-plan.md`.

## Produced Artifacts

| Artifact | Description |
|----------|-------------|
| `PLAN.md` | High-level decomposition plan: domain analysis, service candidates, sequenced phases, risks |
| `reports/microservice-modernization-plan.md` | Full technical specification: service definitions, API surfaces, cross-service flows, infrastructure requirements, Docker Compose layout, Maven multi-module layout |

## Identified Domain Boundaries

| Service | Entities Owned | Tables Owned | Inbound Deps | Outbound Deps |
|---------|---------------|--------------|--------------|---------------|
| `owner-service` | Owner, Person | owners | none | none |
| `pet-service` | Pet, PetType | pets, types | api-gateway | owner-service |
| `visit-service` | Visit | visits | api-gateway | pet-service |
| `vet-service` | Vet, Specialty, Vets | vets, specialties, vet_specialties | api-gateway | none |
| `api-gateway` | none (BFF) | none | Browser | all four services |

## Key Coupling Points Identified

1. **`PetController.findOwner()` @ModelAttribute** — currently an in-process JPA call via `ClinicService`; must become HTTP GET to owner-service.
2. **`VisitController.loadPetWithVisit()` @ModelAttribute** — currently an in-process JPA call; must become HTTP GET to pet-service.
3. **Owner detail JSP view** — currently renders `owner.pets[*].visits[*]` via JPA lazy loading; must be assembled by api-gateway via three separate service calls.
4. **`@Cacheable("vets")` on `ClinicServiceImpl`** — cache must move entirely into vet-service (only one service writes to this cache).
5. **Single `PetclinicInitializer`** — must be split so each service has its own Spring application context bootstrap.

## Recommended Extraction Sequence

| Phase | Target Service | Risk |
|-------|---------------|------|
| 1 | vet-service | Low — no cross-service dependencies |
| 2 | owner-service | Low — no cross-service dependencies |
| 3 | pet-service | Medium — HTTP call to owner-service required |
| 4 | visit-service | Medium — HTTP call to pet-service required |
| 5 | api-gateway | Medium — composite aggregation logic, JSP migration |

## Infrastructure Requirements

- Service discovery: Kubernetes DNS or Spring Cloud Netflix Eureka
- API routing: Spring Cloud Gateway or NGINX ingress
- Circuit breaking: Resilience4j on all inter-service `RestClient` calls
- Distributed tracing: Micrometer Tracing + Zipkin
- Each service runs its own database schema (owners of their own tables only)
- Docker Compose for local development with five service containers

## Validation Required (Per Phase)

1. Unit and controller tests for the extracted service pass in isolation.
2. Integration tests use embedded H2 or HSQLDB scoped to the service's own tables.
3. Cross-service interactions are tested with WireMock stubs for downstream services.
4. Full-stack smoke test via Docker Compose after all five phases are complete.

## No Code Changes Made

This analysis is a planning and documentation deliverable. No production source files were modified. The extraction changes described above are the recommended implementation targets for the next development phase.
