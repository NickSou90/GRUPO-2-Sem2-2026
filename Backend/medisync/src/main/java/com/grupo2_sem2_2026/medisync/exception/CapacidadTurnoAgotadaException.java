package com.grupo2_sem2_2026.medisync.exception;

/**
 * El turno alcanzó el máximo de números de orden disponibles
 * (RN-04 — ReservaService.reservarOrden).
 */
public class CapacidadTurnoAgotadaException extends ReservaException {

    public CapacidadTurnoAgotadaException(String message) {
        super(message);
    }
}
