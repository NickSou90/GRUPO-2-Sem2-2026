package com.grupo2_sem2_2026.medisync.exception;

/**
 * La fecha de vencimiento del pase es inválida: es obligatoria y no puede
 * superar los 365 días (RN-01 — ReservaService.otorgarPase).
 */
public class VigenciaPaseInvalidaException extends ReservaException {

    public VigenciaPaseInvalidaException(String message) {
        super(message);
    }
}
