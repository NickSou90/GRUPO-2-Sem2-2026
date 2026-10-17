package com.grupo2_sem2_2026.medisync.exception;

/**
 * La consulta ya estaba marcada como realizada (RF-15 —
 * HistoriaClinicaService.marcarConsultaRealizada).
 */
public class ConsultaYaRealizadaException extends HistoriaClinicaException {

    public ConsultaYaRealizadaException(String message) {
        super(message);
    }
}
