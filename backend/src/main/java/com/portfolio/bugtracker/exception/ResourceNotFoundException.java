package com.portfolio.bugtracker.exception;

/** Se lanza cuando un ID/nombre no existe en BD. El handler global lo vuelve 404 JSON. */
public class ResourceNotFoundException extends RuntimeException {

    public ResourceNotFoundException(String resourceName, Object id) {
        super(resourceName + " not found with id: " + id);
    }
}
