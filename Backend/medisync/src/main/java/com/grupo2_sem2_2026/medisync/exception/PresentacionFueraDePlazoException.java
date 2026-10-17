package com.grupo2_sem2_2026.medisync.exception;

/**
 * El paciente se presenta con menos de los 15 minutos de antelación exigidos
 * (RF-23, CU 4.3, Flujo Alt. 3 / RN-06 — ReservaService.emitirOrden).
 */
public class PresentacionFueraDePlazoException extends ReservaException {

    public PresentacionFueraDePlazoException(String message) {
        super(message);
    }
}
