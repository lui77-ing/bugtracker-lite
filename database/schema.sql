-- BugTracker Lite — schema + seed (MySQL 8). Re-runnable: drops first.

CREATE DATABASE IF NOT EXISTS bugtracker_db
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE bugtracker_db;

DROP TABLE IF EXISTS tickets;
DROP TABLE IF EXISTS projects;
DROP TABLE IF EXISTS users;

CREATE TABLE users (
    id         BIGINT       NOT NULL AUTO_INCREMENT,
    name       VARCHAR(100) NOT NULL,
    email      VARCHAR(150) NOT NULL,
    role       ENUM('QA', 'DEV') NOT NULL,
    PRIMARY KEY (id),
    UNIQUE KEY uq_users_email (email)
) ENGINE = InnoDB;

CREATE TABLE projects (
    id          BIGINT       NOT NULL AUTO_INCREMENT,
    name        VARCHAR(150) NOT NULL,
    description TEXT,
    created_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id)
) ENGINE = InnoDB;

-- RESTRICT: a project/user with tickets cannot be deleted.
CREATE TABLE tickets (
    id          BIGINT NOT NULL AUTO_INCREMENT,
    title       VARCHAR(200) NOT NULL,
    description TEXT,
    severity    ENUM('LOW', 'MEDIUM', 'HIGH', 'CRITICAL') NOT NULL DEFAULT 'MEDIUM',
    status      ENUM('OPEN', 'IN_PROGRESS', 'RESOLVED', 'CLOSED') NOT NULL DEFAULT 'OPEN',
    project_id  BIGINT NOT NULL,
    reporter_id BIGINT NOT NULL,
    created_at  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_tickets_project (project_id),
    KEY idx_tickets_reporter (reporter_id),
    KEY idx_tickets_status (status),
    KEY idx_tickets_severity (severity),
    CONSTRAINT fk_tickets_project
        FOREIGN KEY (project_id) REFERENCES projects (id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_tickets_reporter
        FOREIGN KEY (reporter_id) REFERENCES users (id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE = InnoDB;

-- Seed: 3 users, 2 projects, 8 tickets (also in seed.sql).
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

-- Verification queries (must run without errors).

-- Q1: referential integrity — every ticket with its project and reporter.
SELECT t.id, t.title, t.severity, t.status,
       p.name AS project_name,
       u.name AS reporter_name, u.role AS reporter_role
FROM tickets t
JOIN projects p ON p.id = t.project_id
JOIN users u ON u.id = t.reporter_id
ORDER BY t.id;

-- Q2: tickets per severity (zeros included via LEFT JOIN).
SELECT s.severity, COUNT(t.id) AS total
FROM (SELECT 'LOW' AS severity UNION ALL SELECT 'MEDIUM'
      UNION ALL SELECT 'HIGH' UNION ALL SELECT 'CRITICAL') s
LEFT JOIN tickets t ON t.severity = s.severity
GROUP BY s.severity
ORDER BY FIELD(s.severity, 'LOW', 'MEDIUM', 'HIGH', 'CRITICAL');

-- Q3: tickets per status and project.
SELECT p.name AS project_name, t.status, COUNT(*) AS total
FROM tickets t
JOIN projects p ON p.id = t.project_id
GROUP BY p.name, t.status
ORDER BY p.name, FIELD(t.status, 'OPEN', 'IN_PROGRESS', 'RESOLVED', 'CLOSED');

-- Extra: OPEN tickets by severity (mirrors GET /api/tickets/summary).
SELECT severity, COUNT(*) AS open_total
FROM tickets
WHERE status = 'OPEN'
GROUP BY severity
ORDER BY FIELD(severity, 'LOW', 'MEDIUM', 'HIGH', 'CRITICAL');
