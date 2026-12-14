package com.portfolio.bugtracker.dto;

import com.portfolio.bugtracker.model.enums.Status;
import jakarta.validation.constraints.NotNull;

/**
 * Body del PATCH /api/tickets/{id}/status: solo {"status": "RESOLVED"}.
 * DTO minimo a proposito: el cliente no puede tocar titulo/proyecto por esta via.
 */
public record UpdateStatusRequest(
        @NotNull(message = "status is required") Status status
) {
}
