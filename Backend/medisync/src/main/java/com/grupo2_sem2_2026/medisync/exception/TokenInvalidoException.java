package com.grupo2_sem2_2026.medisync.exception;

/**
 * El token de sesión provisto no corresponde a una sesión activa
 * (Diseño §2.1.1 y Diagramas de Secuencia).
 */
public class TokenInvalidoException extends RuntimeException {

    public TokenInvalidoException(String message) {
        super(message);
    }
}
