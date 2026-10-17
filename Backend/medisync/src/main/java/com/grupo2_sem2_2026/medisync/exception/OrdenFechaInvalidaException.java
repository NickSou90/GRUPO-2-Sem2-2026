package com.grupo2_sem2_2026.medisync.exception;

/**
 * La orden no corresponde al día actual de la reserva (RF-23, CU 4.3,
 * Flujo Alt. 2 — ReservaService.emitirOrden).
 */
public class OrdenFechaInvalidaException extends ReservaException {

    public OrdenFechaInvalidaException(String message) {
        super(message);
    }
}
