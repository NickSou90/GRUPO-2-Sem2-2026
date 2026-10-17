package com.grupo2_sem2_2026.medisync.exception;

/**
 * El identificador de orden no corresponde a una reserva existente
 * (RF-23, CU 4.3, Flujo Alt. 1 — ReservaService.emitirOrden).
 */
public class OrdenInexistenteException extends ReservaException {

    public OrdenInexistenteException(String message) {
        super(message);
    }
}
