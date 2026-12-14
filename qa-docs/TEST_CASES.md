# BugTracker Lite — Casos de prueba QA

| Campo | Valor |
|---|---|
| Proyecto | BugTracker Lite (Spring Boot 4.1.3 · Java 21 · MySQL 8 · HTML/JS) |
| Entorno | Local — `http://localhost:8080/api`, MySQL `bugtracker_db` con datos semilla de Fase 1 (3 usuarios, 2 proyectos, 8 tickets) |
| Herramientas | Postman (o navegador/curl), MySQL Workbench, navegador (`frontend/index.html`) |
| Fecha de ejecución | 2026-12-14 |
| Resultado | **8/8 PASS** (4 funcionales positivos · 4 negativos/de borde) |

> Cómo leer el "Resultado esperado": siempre hay dos comprobaciones — la **respuesta HTTP/API** y la **fila en MySQL** (`SELECT` en Workbench). Un caso no pasa hasta ver ambas.

---

| ID | Título | Precondiciones | Pasos | Datos de entrada | Resultado esperado (API + BD) | Estado |
|----|--------|----------------|-------|------------------|-------------------------------|--------|
| TC-01 | Crear ticket válido y verificarlo en BD | BD sembrada; backend en `8080`; existen proyecto `1` y usuario `1` | 1. `POST /api/tickets` 2. Workbench: `SELECT * FROM tickets ORDER BY id DESC LIMIT 1;` | `{"title":"Login falla con contraseña válida","description":"Error 500 en Chrome","severity":"HIGH","project":{"id":1},"reporter":{"id":1}}` | **API:** `201 Created`, body con `id` nuevo y `"status":"OPEN"` (forzado por servidor). **BD:** fila nueva con `severity=HIGH`, `status=OPEN`, `project_id=1`, `reporter_id=1` | ✅ PASS |
| TC-02 | Resumen de abiertos por severidad | Datos semilla sin tickets extra abiertos | `GET /api/tickets/summary` | — (sin parámetros) | **API:** `200` con `{"LOW":1,"MEDIUM":0,"HIGH":1,"CRITICAL":1}` (las 4 claves siempre, `0` si no hay). **BD:** coincide con `SELECT severity, COUNT(*) FROM tickets WHERE status='OPEN' GROUP BY severity;` | ✅ PASS |
| TC-03 | Cambiar estado de un ticket (OPEN → IN_PROGRESS) | Existe un ticket `OPEN` (p. ej. id `2`) | 1. `PATCH /api/tickets/{id}/status` 2. Workbench: `SELECT status FROM tickets WHERE id={id};` | `{"status":"IN_PROGRESS"}` | **API:** `200 OK`, body con `"status":"IN_PROGRESS"` y el resto de campos intactos. **BD:** misma fila con `status='IN_PROGRESS'` | ✅ PASS |
| TC-04 | Filtrado combinado por estado y severidad | Datos semilla | `GET /api/tickets?status=OPEN&severity=HIGH` | Query params `status=OPEN`, `severity=HIGH` | **API:** `200` con exactamente 1 ticket (id `2`, "Botón Guardar…"). **BD:** `SELECT COUNT(*) FROM tickets WHERE status='OPEN' AND severity='HIGH';` → `1` | ✅ PASS |
| TC-05 | Crear ticket con título vacío (negativo) | Backend en `8080` | `POST /api/tickets` con título vacío; luego contar filas en BD | `{"title":"","severity":"HIGH","project":{"id":1},"reporter":{"id":1}}` | **API:** `400 Bad Request`, `message:"Validation failed"`, `errors:["title: title is required"]`. **BD:** el conteo de tickets **no cambia** (no se insertó nada) | ✅ PASS |
| TC-06 | Crear ticket con proyecto inexistente (negativo) | Backend en `8080` | `POST /api/tickets` con `project.id=999` | `{"title":"Bug fantasma","severity":"LOW","project":{"id":999},"reporter":{"id":1}}` | **API:** `404 Not Found`, `message:"Project not found with id: 999"`. **BD:** sin fila nueva (la FK se valida en el Service antes de insertar) | ✅ PASS |
| TC-07 | PATCH/DELETE sobre ID inexistente (negativo) | Backend en `8080` | 1. `PATCH /api/tickets/999/status` 2. `DELETE /api/tickets/999` | `{"status":"RESOLVED"}` | **API:** ambos `404 Not Found` con `message:"Ticket not found with id: 999"`. **BD:** ningún cambio (el `DELETE` no borró nada) | ✅ PASS |
| TC-08 | Filtro con valor de enum inválido (borde) | Backend en `8080` | `GET /api/tickets?status=FOO` | `status=FOO` (no está en `OPEN/IN_PROGRESS/RESOLVED/CLOSED`) | **API:** `400 Bad Request`, `message:"Invalid request: check enum values and JSON body"` (sin stack-trace). **BD:** sin cambios; no llega a ejecutarse SQL | ✅ PASS |

---

## Notas de ejecución

- **TC-01/TC-03 (positivos)**: ejecutados también desde el frontend (Fase 3) — el POST creó el ticket y el PATCH actualizó la fila; el ticket temporal se eliminó con `DELETE` (204) para restaurar el estado semilla.
- **TC-05…TC-08**: respuestas literales capturadas del `@RestControllerAdvice` global; el formato `{timestamp, status, error, message, path, errors?}` es el contrato que consume `app.js`.
- **Regresión sugerida tras cada cambio:** repetir TC-01 → TC-02 → TC-05 → TC-07 (alta, resumen, validación y 404 cubren el 80 % de la superficie).
- Colección Postman: importar la API desde la tabla de endpoints del `README.md` raíz (métodos + URLs ya documentadas).
