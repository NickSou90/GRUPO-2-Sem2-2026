package com.grupo2_sem2_2026.medisync.exception;

/**
 * Base de las excepciones del subsistema de autenticación (RF-01 a RF-04,
 * firmas.md §1). Nombre corto de {@code AutenticacionException}
 * (firmas.md) — a confirmar en checkpoint M1.
 */
public class AuthException extends RuntimeException {

    public AuthException(String message) {
        super(message);
    }
}
