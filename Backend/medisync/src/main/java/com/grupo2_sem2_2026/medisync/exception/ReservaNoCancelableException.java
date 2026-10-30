package com.grupo2_sem2_2026.medisync.exception;

/**
 * La reserva no se puede cancelar por su estado: ya fue cancelada o la orden
 * ya fue emitida en ventanilla (RF-09 — ReservaService.cancelarReserva).
 */
public class ReservaNoCancelableException extends ReservaException {

    public ReservaNoCancelableException(String message) {
        super(message);
    }
}
