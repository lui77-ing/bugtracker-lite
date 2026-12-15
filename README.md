# BugTracker Lite

![Dashboard](docs/screenshots/dashboard.png)

![MySQL Workbench — verification query results](docs/screenshots/workbench-results.png)

> **ES:** Gestor web de tickets para reportar y dar seguimiento a bugs, construido por fases (SQL → API REST → frontend → QA) como proyecto de portafolio para roles de **QA Tester Manual Junior**, **Soporte Técnico TI** y **Trainee Backend**.
>
> **EN:** A web ticket manager to report and track bugs, built phase by phase (SQL → REST API → frontend → QA) as a portfolio project for **Junior Manual QA Tester**, **IT Support** and **Trainee Backend** roles.

## What problem does it solve? / ¿Qué problema resuelve?

Small teams track bugs in scattered chats and spreadsheets: no severity, no status, no ownership. BugTracker Lite centralizes reports in one place — each ticket has a **project**, a **reporter (QA)**, a **severity** (`LOW…CRITICAL`) and a **status** (`OPEN → IN_PROGRESS → RESOLVED → CLOSED`) — and gives a live dashboard of open tickets per severity.

## Tech stack / Stack

| Layer | Tech |
|---|---|
| Frontend | HTML5, CSS3 (high contrast, responsive), vanilla JavaScript (`fetch`), no external libraries |
| Backend | Java 21, Spring Boot 4.1.3 (Spring WebMVC, Spring Data JPA, Bean Validation) |
| Database | MySQL 8 (InnoDB, foreign keys, ENUM columns) |
| Build | Maven wrapper (`mvnw`), generated with Spring Initializr (`com.portfolio:bugtracker`) |

## Architecture / Arquitectura

```text
Browser (frontend/index.html + app.js)
    │  fetch()  →  http://localhost:8080/api
    ▼
REST Controllers (/api/tickets, /api/users, /api/projects)
    │
    ▼
TicketService            ← business rules (create = always OPEN, FK checks, summary with zeros)
    │
    ▼
Spring Data JPA Repositories (JpaRepository + derived queries + 1 JPQL aggregate)
    │
    ▼
MySQL 8  (bugtracker_db: users · projects · tickets)
```

Global error handling with `@RestControllerAdvice` returns a stable JSON contract —
`{timestamp, status, error, message, path, errors?}` — with **404** for missing IDs,
**400** for validation failures and **500** without leaking stack traces.

## Database model / Modelo de datos

```text
users    (id PK, name, email UNIQUE NOT NULL, role ENUM('QA','DEV'))
projects (id PK, name NOT NULL, description, created_at TIMESTAMP)
tickets  (id PK, title NOT NULL, description,
          severity ENUM('LOW','MEDIUM','HIGH','CRITICAL'),
          status   ENUM('OPEN','IN_PROGRESS','RESOLVED','CLOSED'),
          project_id  FK → projects.id,
          reporter_id FK → users.id,
          created_at TIMESTAMP)
```

Full DDL + seed data (3 users, 2 projects, 8 tickets) and verification queries:
[`database/schema.sql`](database/schema.sql) · [`database/seed.sql`](database/seed.sql)

## API endpoints

| Method | Endpoint | Description | Success |
|---|---|---|---|
| `POST` | `/api/tickets` | Create ticket (status forced to `OPEN`) | `201` |
| `GET` | `/api/tickets?status=&severity=` | List tickets, optional filters | `200` |
| `GET` | `/api/tickets/summary` | Open-ticket count per severity (`LOW/MEDIUM/HIGH/CRITICAL`, zeros included) | `200` |
| `PATCH` | `/api/tickets/{id}/status` | Update **only** the status — body `{"status":"RESOLVED"}` | `200` |
| `DELETE` | `/api/tickets/{id}` | Delete ticket | `204` |
| `GET` | `/api/users` · `/api/projects` | Feed the frontend form dropdowns | `200` |

Error contract: `404` → `{"message":"Ticket not found with id: 999", …}` ·
`400` → `{"message":"Validation failed","errors":["title: title is required"], …}`

## Run it locally / Ejecución local

**Prerequisites:** Java 17+ (developed on 21), MySQL 8 running on `localhost:3306`.

```bash
# 1) Database — run database/schema.sql in MySQL Workbench (creates bugtracker_db + seed).
#    Then create a dedicated app user (never use root in application.properties):
#      CREATE USER 'bugtracker_app'@'localhost' IDENTIFIED BY 'your-password';
#      GRANT ALL PRIVILEGES ON bugtracker_db.* TO 'bugtracker_app'@'localhost';
#      FLUSH PRIVILEGES;

# 2) Backend — copy the example config and put YOUR password in it
#    (application.properties is gitignored on purpose):
cp backend/src/main/resources/application.properties.example \
   backend/src/main/resources/application.properties
#    → edit spring.datasource.password=TU_CONTRASEÑA_AQUI

cd backend
./mvnw.cmd spring-boot:run        # Windows; on Linux/macOS: ./mvnw spring-boot:run
#    → "Started BugtrackerApplication", Tomcat on port 8080
#      (spring.jpa.hibernate.ddl-auto=validate: Hibernate checks the schema, never alters it)

# 3) Frontend — just open the file in your browser (no server needed):
#    frontend/index.html        (the backend allows CORS for local files)
```

## Quality Assurance & Testing

Manual test plan with 8 cases (**8/8 PASS**, executed against the API + MySQL):
functional positives (create + DB check, summary, status change, combined filters)
and negatives/edge cases (empty title → 400, nonexistent project → 404,
PATCH/DELETE on missing ID → 404, invalid enum filter → 400).

[`qa-docs/TEST_CASES.md`](qa-docs/TEST_CASES.md)

## Project structure / Estructura

```text
bugtracker-lite/
├── backend/                 Spring Boot app (com.portfolio.bugtracker)
│   ├── model/               User · Project · Ticket entities + enums
│   ├── repository/          Spring Data JPA repositories
│   ├── service/             TicketService (business rules)
│   ├── controller/          Ticket · User · Project REST controllers
│   ├── exception/           ResourceNotFoundException + @RestControllerAdvice
│   ├── dto/                 UpdateStatusRequest (PATCH body)
│   ├── config/              CORS for local frontend
│   └── resources/           application.properties.example (real one is gitignored)
├── frontend/                index.html · styles.css · app.js (vanilla JS)
├── database/                schema.sql (DDL+seed+checks) · seed.sql
├── docs/
│   └── screenshots/         dashboard.png · workbench-results.png
├── qa-docs/                 TEST_CASES.md
└── README.md
```

## Design decisions (worth explaining in an interview)

- **`ddl-auto=validate`** — the hand-written SQL is the source of truth; Hibernate only verifies.
- **Service-layer rules** — a ticket is always born `OPEN`, and `project_id`/`reporter_id` are checked against the DB (404) before insert; the controller only speaks HTTP.
- **Summary always returns the 4 severities** (zeros included) so the dashboard renders 4 complete cards.
- **No back-relations (`@OneToMany`)** and `open-in-view=false` — clean JSON without recursion, explicit transactions.
- **CORS is wide open for local development** (`allowedOriginPatterns("*")`, no credentials) — it must be restricted to the real frontend domain in production. There is **no authentication yet** (intentional MVP scope).

## Roadmap / Mejoras futuras

Auth (Spring Security + JWT), DTOs instead of entities in responses, pagination, ticket detail/edit endpoint, and automated tests (JUnit/MockMvc + Testcontainers).
