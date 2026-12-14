package com.portfolio.bugtracker.repository;

import com.portfolio.bugtracker.model.User;
import org.springframework.data.jpa.repository.JpaRepository;

/** CRUD completo heredado de JpaRepository; consultas derivadas si hicieran falta. */
public interface UserRepository extends JpaRepository<User, Long> {
}
