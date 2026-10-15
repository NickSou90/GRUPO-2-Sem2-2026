package com.grupo2_sem2_2026.medisync.exception;

/**
 * Las credenciales provistas en el inicio de sesión no corresponden a un
 * usuario válido o activo (Diseño §2.1.1, AutentificacionService).
 */
public class CredencialesInvalidasException extends RuntimeException {

    public CredencialesInvalidasException(String message) {
        super(message);
    }
}
