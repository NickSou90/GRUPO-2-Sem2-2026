package com.grupo2_sem2_2026.medisync.exception;

/**
 * La contraseña actual no coincide con la de la cuenta (RF-03 —
 * AuthService.cambiarPassword).
 */
public class PasswordActualIncorrectaException extends AuthException {

    public PasswordActualIncorrectaException(String message) {
        super(message);
    }
}
