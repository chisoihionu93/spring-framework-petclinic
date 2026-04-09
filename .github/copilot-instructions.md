# Copilot Instructions — Spring Framework PetClinic

## What This Repo Is

A **Spring Framework PetClinic sample application** demonstrating a classic 3-layer architecture using plain Spring Framework (not Spring Boot). It covers Spring MVC, Spring Data JPA, Hibernate, and JDBC with multiple database backends.

## Tech Stack

| Layer | Technology |
|---|---|
| Language | Java 17 |
| Framework | Spring Framework 7.0.3 (XML config, no Spring Boot) |
| Web | Spring MVC, JSP/JSTL, WebJars (Bootstrap 5) |
| Persistence | Spring Data JPA, Hibernate 7, JDBC |
| Validation | Hibernate Validator 9 |
| Build | Maven (wrapper: `mvnw` / `mvnw.cmd`) |
| Server | Embedded Jetty (`jetty-maven-plugin`) |
| Logging | SLF4J + Logback |
| Testing | JUnit Jupiter, Mockito, AssertJ, Hamcrest |
| Databases | H2 (default), HSQLDB, MySQL, PostgreSQL |

## Project Structure

```
src/main/java/.../petclinic/
├── model/          # Domain entities (Owner, Pet, Vet, Visit, etc.)
├── repository/     # Repository interfaces + implementations (jpa/, jdbc/, springdatajpa/)
├── service/        # ClinicService facade (interface + impl)
├── web/            # Spring MVC controllers and formatters/validators
└── util/           # Utility classes

src/main/resources/
├── spring/         # XML Spring configuration files
├── db/             # SQL schema and data scripts per database
└── messages/       # i18n properties (en, de, es)

src/main/webapp/
├── WEB-INF/jsp/    # JSP views (owners, pets, vets)
└── resources/      # Static assets (CSS/SCSS, fonts, images)

src/test/java/.../petclinic/
├── model/          # Model unit tests
├── service/        # Service integration tests
└── web/            # Controller tests (Spring MVC Test)
```

## Architecture

This app uses a strict **3-layer architecture**: `web → service → repository`.

- Controllers in `web/` call only `ClinicService` (never repositories directly).
- `ClinicService` is a facade interface; `ClinicServiceImpl` is the sole implementation and is `@Transactional`.
- Repository layer has three interchangeable implementations under `repository/jpa/`, `repository/jdbc/`, and `repository/springdatajpa/`. The active implementation is selected via Spring XML config profiles.
- Spring context is bootstrapped via `PetclinicInitializer` (no `web.xml`).

## Key Conventions

- **XML configuration over annotations for wiring.** Spring beans are declared in `src/main/resources/spring/*.xml`. Annotations (`@Controller`, `@Service`, `@Repository`) are used for component scanning, but application context structure is XML-driven.
- **Package root:** `org.springframework.samples.petclinic`
- **Entities extend `BaseEntity`** (has `id`) or `NamedEntity` (adds `name`). `Person` adds `firstName`/`lastName`.
- **`@Cacheable` on `findVets()`** — vetList is cached with Caffeine. Do not remove caching without updating `tools-config.xml`.
- **i18n:** All user-facing strings use `messages.properties`. Add keys to all locale files when adding new UI text.
- **SCSS source:** CSS is compiled from `src/main/webapp/resources/scss/` via the `libsass-maven-plugin` during build — do not edit `.css` files directly.

## Running the Application

```bash
# Default (H2 in-memory database)
./mvnw jetty:run-war          # Linux/macOS
./mvnw.cmd jetty:run-war      # Windows

# MySQL profile
./mvnw jetty:run-war -P MySQL

# PostgreSQL profile
./mvnw jetty:run-war -P PostgreSQL
```

Access at: http://localhost:8080/

## Running Tests

```bash
./mvnw test
./mvnw.cmd test               # Windows
```

## Database Profiles

| Profile | Driver | Default URL |
|---|---|---|
| *(default)* | H2 | in-memory |
| `HSQLDB` | HSQLDB | in-memory |
| `MySQL` | `com.mysql.cj.jdbc.Driver` | `jdbc:mysql://localhost:3306/petclinic` |
| `PostgreSQL` | PostgreSQL | `jdbc:postgresql://localhost:5432/petclinic` |

SQL scripts are in `src/main/resources/db/<profile>/schema.sql` and `data.sql`.

## Docker

```bash
# Run with Docker (H2, no external DB needed)
docker run -p 8080:8080 springcommunity/spring-framework-petclinic

# Build image with Jib
./mvnw jib:dockerBuild
```

