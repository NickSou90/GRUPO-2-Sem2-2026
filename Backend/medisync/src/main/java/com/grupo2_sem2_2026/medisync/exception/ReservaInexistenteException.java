package com.grupo2_sem2_2026.medisync.exception;

/**
 * No existe la reserva referenciada en la operación (RF-09, RF-11 —
 * ReservaService.cancelarReserva / obtenerReserva).
 */
public class ReservaInexistenteException extends ReservaException {

    public ReservaInexistenteException(String message) {
        super(message);
    }
}
