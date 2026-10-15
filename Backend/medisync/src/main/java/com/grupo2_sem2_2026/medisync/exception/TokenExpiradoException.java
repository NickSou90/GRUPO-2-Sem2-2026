package com.grupo2_sem2_2026.medisync.exception;

/**
 * El token de sesión provisto ya expiró (Diseño §2.1.1, "entre otras"
 * excepciones de autenticación).
 */
public class TokenExpiradoException extends RuntimeException {

    public TokenExpiradoException(String message) {
        super(message);
    }
}
