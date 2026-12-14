package com.portfolio.bugtracker.controller;

import com.portfolio.bugtracker.dto.UpdateStatusRequest;
import com.portfolio.bugtracker.model.Ticket;
import com.portfolio.bugtracker.model.enums.Severity;
import com.portfolio.bugtracker.model.enums.Status;
import com.portfolio.bugtracker.service.TicketService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.Map;

/** API REST de tickets: /api/tickets. Sin logica de negocio: delega al Service. */
@RestController
@RequestMapping("/api/tickets")
public class TicketController {

    private final TicketService ticketService;

    public TicketController(TicketService ticketService) {
        this.ticketService = ticketService;
    }

    /** POST /api/tickets -> 201 Created (con el ticket creado en el body). */
    @PostMapping
    public ResponseEntity<Ticket> createTicket(@Valid @RequestBody Ticket ticket) {
        Ticket saved = ticketService.createTicket(ticket);
        return ResponseEntity.status(HttpStatus.CREATED).body(saved);
    }

    /** GET /api/tickets?status=OPEN&severity=HIGH (ambos opcionales) -> 200. */
    @GetMapping
    public List<Ticket> getTickets(@RequestParam(required = false) Status status,
                                   @RequestParam(required = false) Severity severity) {
        return ticketService.getTickets(status, severity);
    }

    /**
     * GET /api/tickets/summary -> {"LOW":n,"MEDIUM":n,"HIGH":n,"CRITICAL":n}
     * Conteo de tickets OPEN por severidad (tarjetas del frontend, Fase 3).
     */
    @GetMapping("/summary")
    public Map<String, Long> getSummary() {
        Map<Severity, Long> bySeverity = ticketService.getOpenSummaryBySeverity();
        // LinkedHashMap: claves String ("LOW"...) en orden estable LOW->CRITICAL.
        Map<String, Long> ordered = new java.util.LinkedHashMap<>();
        for (Severity severity : Severity.values()) {
            ordered.put(severity.name(), bySeverity.getOrDefault(severity, 0L));
        }
        return ordered;
    }

    /** PATCH /api/tickets/{id}/status  body: {"status":"IN_PROGRESS"} -> 200. */
    @PatchMapping("/{id}/status")
    public Ticket updateStatus(@PathVariable Long id,
                               @Valid @RequestBody UpdateStatusRequest request) {
        return ticketService.updateStatus(id, request.status());
    }

    /** DELETE /api/tickets/{id} -> 204 No Content (sin body). */
    @DeleteMapping("/{id}")
    public ResponseEntity<Void> deleteTicket(@PathVariable Long id) {
        ticketService.deleteTicket(id);
        return ResponseEntity.noContent().build();
    }
}
