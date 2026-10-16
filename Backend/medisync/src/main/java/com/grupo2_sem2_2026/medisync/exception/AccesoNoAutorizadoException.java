package com.grupo2_sem2_2026.medisync.exception;

/**
 * El usuario autenticado no tiene acceso al dato u operación intentada
 * (compartida: RF-11, RF-14, RF-16, RF-21, RF-22 — control de acceso por
 * pertenencia del dato, no solo por rol).
 */
public class AccesoNoAutorizadoException extends RuntimeException {

    public AccesoNoAutorizadoException(String message) {
        super(message);
    }
}
