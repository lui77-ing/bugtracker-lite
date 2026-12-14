package com.portfolio.bugtracker.repository;

import com.portfolio.bugtracker.model.Project;
import org.springframework.data.jpa.repository.JpaRepository;

/** CRUD completo heredado de JpaRepository. */
public interface ProjectRepository extends JpaRepository<Project, Long> {
}
