package com.portfolio.bugtracker.repository;

import com.portfolio.bugtracker.model.Ticket;
import com.portfolio.bugtracker.model.enums.Severity;
import com.portfolio.bugtracker.model.enums.Status;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

import java.util.List;

public interface TicketRepository extends JpaRepository<Ticket, Long> {

    /** Filtros opcionales de GET /api/tickets (metodos derivados, sin SQL a mano). */
    List<Ticket> findByStatus(Status status);

    List<Ticket> findBySeverity(Severity severity);

    List<Ticket> findByStatusAndSeverity(Status status, Severity severity);

    /**
     * Resumen del dashboard: tickets OPEN agrupados por severidad.
     * Devuelve filas [Severity, Conteo]; las severidades sin tickets OPEN
     * no aparecen aqui: el Service las rellena con 0.
     */
    @Query("SELECT t.severity, COUNT(t) FROM Ticket t WHERE t.status = :status GROUP BY t.severity")
    List<Object[]> countBySeverityWhereStatus(Status status);
}
