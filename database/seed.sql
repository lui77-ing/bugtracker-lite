-- =====================================================================
-- BugTracker Lite - Datos semilla (seed) separados del esquema.
-- Uso: ejecutar DESPUES de schema.sql solo si quieres re-sembrar datos
-- sin recrear tablas. Ojo: si ya existen esos id/email, dara error de
-- duplicado a proposito (protege contra doble ejecucion accidental).
-- =====================================================================

USE bugtracker_db;

INSERT INTO users (id, name, email, role) VALUES
(1, 'Maria QA',    'maria.qa@bugtracker.local', 'QA'),
(2, 'Carlos Dev',  'carlos.dev@bugtracker.local', 'DEV'),
(3, 'Ana QA',      'ana.qa@bugtracker.local',   'QA');

INSERT INTO projects (id, name, description) VALUES
(1, 'BugTracker Lite', 'Gestor web de tickets y reporte de errores'),
(2, 'Web Corporativa', 'Sitio institucional del cliente (redisenio 2026)');

INSERT INTO tickets (id, title, description, severity, status, project_id, reporter_id) VALUES
(1, 'Login falla con contrasena valida',        'Error 500 al iniciar sesion con credenciales correctas en Chrome.', 'CRITICAL', 'OPEN',        1, 1),
(2, 'Boton Guardar no responde en Safari',      'Al hacer clic no ocurre nada; sin errores en consola visibles.',     'HIGH',     'OPEN',        1, 3),
(3, 'Texto del footer cortado en movil',        'El pie de pagina se desborda en pantallas < 380px.',                  'LOW',      'OPEN',        2, 1),
(4, 'Busqueda devuelve duplicados',             'Mismo ticket aparece dos veces al filtrar por titulo.',               'MEDIUM',   'IN_PROGRESS', 1, 3),
(5, 'Timeout al exportar reporte PDF',          'Exportacion tarda > 30 s y la API devuelve 504.',                      'HIGH',     'IN_PROGRESS', 1, 1),
(6, 'Formulario acepta email sin @',            'Se puede enviar "abc" como email sin validacion.',                       'MEDIUM',   'RESOLVED',    2, 3),
(7, 'Favicon 404 en consola',                   'GET /favicon.ico devuelve 404 en cada carga.',                           'LOW',      'RESOLVED',    2, 1),
(8, 'Perdida de datos al editar ticket',        'Al cambiar el estado se borra la descripcion del ticket.',             'CRITICAL', 'CLOSED',      1, 3);
