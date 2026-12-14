package com.portfolio.bugtracker.repository;

import com.portfolio.bugtracker.model.User;
import org.springframework.data.jpa.repository.JpaRepository;

public interface UserRepository extends JpaRepository<User, Long> {
}
