-- =====================================================================
-- BugTracker Lite - Fase 1: Esquema de base de datos (MySQL 8)
-- Ejecutar completo en MySQL Workbench (o con el cliente mysql).
-- Por que DROP TABLE IF EXISTS: hace el script re-ejecutable / idempotente
-- sin errores de "tabla ya existe" al probar de nuevo.
-- =====================================================================

CREATE DATABASE IF NOT EXISTS bugtracker_db
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE bugtracker_db;

-- Orden inverso a las dependencias (tickets referencia a las otras dos)
DROP TABLE IF EXISTS tickets;
DROP TABLE IF EXISTS projects;
DROP TABLE IF EXISTS users;

-- ---------------------------------------------------------------------
-- 1. users: quien reporta (QA) y quien resuelve (DEV).
--    email UNIQUE + NOT NULL: cada persona se identifica una sola vez.
-- ---------------------------------------------------------------------
CREATE TABLE users (
    id         BIGINT       NOT NULL AUTO_INCREMENT,
    name       VARCHAR(100) NOT NULL,
    email      VARCHAR(150) NOT NULL,
    role       ENUM('QA', 'DEV') NOT NULL,
    PRIMARY KEY (id),
    UNIQUE KEY uq_users_email (email)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 2. projects: agrupacion logica de tickets.
-- ---------------------------------------------------------------------
CREATE TABLE projects (
    id          BIGINT       NOT NULL AUTO_INCREMENT,
    name        VARCHAR(150) NOT NULL,
    description TEXT,
    created_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- 3. tickets: el nucleo del sistema.
--    FK a projects  -> un ticket siempre pertenece a un proyecto.
--    FK a users     -> reporter_id = autor del reporte (QA).
--    ON DELETE RESTRICT (default): no se puede borrar un proyecto/usuario
--    con tickets asociados; hay que borrar/mover los tickets primero.
--    ENGINE=InnoDB: obligatorio para que MySQL respete las FK.
-- ---------------------------------------------------------------------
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

-- =====================================================================
-- DATOS SEMILLA (seed): 3 usuarios, 2 proyectos, 8 tickets variados.
-- Tambien disponible por separado en seed.sql -- ver ese archivo.
-- =====================================================================
INSERT INTO users (id, name, email, role) VALUES
(1, 'Maria QA',    'maria.qa@bugtracker.local', 'QA'),
(2, 'Carlos Dev',  'carlos.dev@bugtracker.local', 'DEV'),
(3, 'Ana QA',      'ana.qa@bugtracker.local',   'QA');

INSERT INTO projects (id, name, description) VALUES
(1, 'BugTracker Lite', 'Gestor web de tickets y reporte de errores'),
(2, 'Web Corporativa', 'Sitio institucional del cliente (redisenio 2026)');

-- Variedad buscada a proposito: las 4 severidades y los 4 estados
-- aparecen, para que filtros/resumen devuelvan datos no vacios.
INSERT INTO tickets (id, title, description, severity, status, project_id, reporter_id) VALUES
(1, 'Login falla con contrasena valida',        'Error 500 al iniciar sesion con credenciales correctas en Chrome.', 'CRITICAL', 'OPEN',        1, 1),
(2, 'Boton Guardar no responde en Safari',      'Al hacer clic no ocurre nada; sin errores en consola visibles.',     'HIGH',     'OPEN',        1, 3),
(3, 'Texto del footer cortado en movil',        'El pie de pagina se desborda en pantallas < 380px.',                  'LOW',      'OPEN',        2, 1),
(4, 'Busqueda devuelve duplicados',             'Mismo ticket aparece dos veces al filtrar por titulo.',               'MEDIUM',   'IN_PROGRESS', 1, 3),
(5, 'Timeout al exportar reporte PDF',          'Exportacion tarda > 30 s y la API devuelve 504.',                      'HIGH',     'IN_PROGRESS', 1, 1),
(6, 'Formulario acepta email sin @',            'Se puede enviar "abc" como email sin validacion.',                       'MEDIUM',   'RESOLVED',    2, 3),
(7, 'Favicon 404 en consola',                   'GET /favicon.ico devuelve 404 en cada carga.',                           'LOW',      'RESOLVED',    2, 1),
(8, 'Perdida de datos al editar ticket',        'Al cambiar el estado se borra la descripcion del ticket.',             'CRITICAL', 'CLOSED',      1, 3);

-- =====================================================================
-- CONSULTAS DE VERIFICACION (Fase 1: deben ejecutarse sin errores)
-- =====================================================================

-- Q1. Integridad referencial: cada ticket con su proyecto y su reportante.
--     Si una FK estuviera rota, MySQL no habria permitido el INSERT.
SELECT t.id, t.title, t.severity, t.status,
       p.name AS project_name,
       u.name AS reporter_name, u.role AS reporter_role
FROM tickets t
JOIN projects p ON p.id = t.project_id
JOIN users u ON u.id = t.reporter_id
ORDER BY t.id;

-- Q2. Conteo de tickets por severidad (todas las severidades aparecen,
--     incluso con 0 gracias al LEFT JOIN desde una lista derivada).
SELECT s.severity, COUNT(t.id) AS total
FROM (SELECT 'LOW' AS severity UNION ALL SELECT 'MEDIUM'
      UNION ALL SELECT 'HIGH' UNION ALL SELECT 'CRITICAL') s
LEFT JOIN tickets t ON t.severity = s.severity
GROUP BY s.severity
ORDER BY FIELD(s.severity, 'LOW', 'MEDIUM', 'HIGH', 'CRITICAL');

-- Q3. Conteo por estado y proyecto: vista para el dashboard de QA.
SELECT p.name AS project_name, t.status, COUNT(*) AS total
FROM tickets t
JOIN projects p ON p.id = t.project_id
GROUP BY p.name, t.status
ORDER BY p.name, FIELD(t.status, 'OPEN', 'IN_PROGRESS', 'RESOLVED', 'CLOSED');

-- Extra (anticipa el endpoint GET /api/tickets/summary de la Fase 2):
-- tickets OPEN agrupados por severidad.
SELECT severity, COUNT(*) AS open_total
FROM tickets
WHERE status = 'OPEN'
GROUP BY severity
ORDER BY FIELD(severity, 'LOW', 'MEDIUM', 'HIGH', 'CRITICAL');
