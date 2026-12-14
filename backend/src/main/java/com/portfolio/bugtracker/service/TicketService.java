package com.portfolio.bugtracker.service;

import com.portfolio.bugtracker.exception.ResourceNotFoundException;
import com.portfolio.bugtracker.model.Project;
import com.portfolio.bugtracker.model.Ticket;
import com.portfolio.bugtracker.model.User;
import com.portfolio.bugtracker.model.enums.Severity;
import com.portfolio.bugtracker.model.enums.Status;
import com.portfolio.bugtracker.repository.ProjectRepository;
import com.portfolio.bugtracker.repository.TicketRepository;
import com.portfolio.bugtracker.repository.UserRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.EnumMap;
import java.util.List;
import java.util.Map;

@Service
@Transactional
public class TicketService {

    private final TicketRepository ticketRepository;
    private final ProjectRepository projectRepository;
    private final UserRepository userRepository;

    public TicketService(TicketRepository ticketRepository,
                         ProjectRepository projectRepository,
                         UserRepository userRepository) {
        this.ticketRepository = ticketRepository;
        this.projectRepository = projectRepository;
        this.userRepository = userRepository;
    }

    // Status is forced to OPEN; project/reporter ids must exist (404 otherwise).
    public Ticket createTicket(Ticket ticket) {
        Project project = projectRepository.findById(ticket.getProject().getId())
                .orElseThrow(() -> new ResourceNotFoundException("Project", ticket.getProject().getId()));
        User reporter = userRepository.findById(ticket.getReporter().getId())
                .orElseThrow(() -> new ResourceNotFoundException("User", ticket.getReporter().getId()));

        ticket.setProject(project);
        ticket.setReporter(reporter);
        ticket.setStatus(Status.OPEN);
        ticket.setId(null);
        return ticketRepository.save(ticket);
    }

    @Transactional(readOnly = true)
    public List<Ticket> getTickets(Status status, Severity severity) {
        if (status != null && severity != null) {
            return ticketRepository.findByStatusAndSeverity(status, severity);
        }
        if (status != null) {
            return ticketRepository.findByStatus(status);
        }
        if (severity != null) {
            return ticketRepository.findBySeverity(severity);
        }
        return ticketRepository.findAll();
    }

    public Ticket updateStatus(Long id, Status newStatus) {
        Ticket ticket = ticketRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Ticket", id));
        ticket.setStatus(newStatus);
        return ticket;
    }

    public void deleteTicket(Long id) {
        Ticket ticket = ticketRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Ticket", id));
        ticketRepository.delete(ticket);
    }

    // Always returns all four severities (0 when none open) for the dashboard.
    @Transactional(readOnly = true)
    public Map<Severity, Long> getOpenSummaryBySeverity() {
        Map<Severity, Long> summary = new EnumMap<>(Severity.class);
        for (Severity severity : Severity.values()) {
            summary.put(severity, 0L);
        }
        ticketRepository.countBySeverityWhereStatus(Status.OPEN)
                .forEach(row -> summary.put((Severity) row[0], (Long) row[1]));
        return summary;
    }
}
