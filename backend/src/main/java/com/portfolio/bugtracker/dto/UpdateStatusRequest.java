package com.portfolio.bugtracker.dto;

import com.portfolio.bugtracker.model.enums.Status;
import jakarta.validation.constraints.NotNull;

/** PATCH body: status only. */
public record UpdateStatusRequest(
        @NotNull(message = "status is required") Status status
) {
}
