package com.grupo2_sem2_2026.medisync.exception;

/**
 * La vigencia del pase es inválida: es obligatoria y va de 1 a 12 meses
 * (RN-01 — ReservaService.otorgarPase).
 */
public class VigenciaPaseInvalidaException extends ReservaException {

    public VigenciaPaseInvalidaException(String message) {
        super(message);
    }
}
