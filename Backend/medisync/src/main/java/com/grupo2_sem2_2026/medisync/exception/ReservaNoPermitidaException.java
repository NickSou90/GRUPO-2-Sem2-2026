package com.grupo2_sem2_2026.medisync.exception;

/**
 * La cuenta con perfil Médico no puede reservar órdenes de consulta
 * (RN-08 — ReservaService.reservarOrden).
 */
public class ReservaNoPermitidaException extends ReservaException {

    public ReservaNoPermitidaException(String message) {
        super(message);
    }
}
