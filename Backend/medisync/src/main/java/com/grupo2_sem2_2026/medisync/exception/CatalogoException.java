package com.grupo2_sem2_2026.medisync.exception;

/**
 * Base de las excepciones del subsistema de datos base del sistema
 * (RF-25, RF-26, RF-28, RF-29, RF-30, RF-31 — firmas.md §6).
 */
public class CatalogoException extends RuntimeException {

    public CatalogoException(String message) {
        super(message);
    }
}
