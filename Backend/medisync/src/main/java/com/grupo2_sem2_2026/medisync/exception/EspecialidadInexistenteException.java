package com.grupo2_sem2_2026.medisync.exception;

/**
 * No existe la especialidad referenciada en la operación (compartida:
 * RF-17, RF-29 — ReservaService / CatalogoService).
 */
public class EspecialidadInexistenteException extends RuntimeException {

    public EspecialidadInexistenteException(String message) {
        super(message);
    }
}
