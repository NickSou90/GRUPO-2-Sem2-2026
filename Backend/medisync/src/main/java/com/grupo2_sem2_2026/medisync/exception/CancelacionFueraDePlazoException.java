package com.grupo2_sem2_2026.medisync.exception;

/**
 * Se intenta cancelar con menos de las 48 hs de antelación exigidas
 * (RN-05 — ReservaService.cancelarReserva).
 */
public class CancelacionFueraDePlazoException extends ReservaException {

    public CancelacionFueraDePlazoException(String message) {
        super(message);
    }
}
