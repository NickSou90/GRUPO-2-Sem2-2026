package com.grupo2_sem2_2026.medisync.exception;

/**
 * Base de las excepciones del subsistema de cuentas y perfiles de usuario
 * (RF-05, RF-07, RF-27, RF-33, RF-34 — firmas.md §2).
 */
public class UsuarioException extends RuntimeException {

    public UsuarioException(String message) {
        super(message);
    }
}
