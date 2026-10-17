package com.grupo2_sem2_2026.medisync.exception;

/**
 * No existe la consulta referenciada en la operación (RF-13, RF-15 —
 * HistoriaClinicaService.obtenerDetalleConsulta / marcarConsultaRealizada).
 */
public class ConsultaInexistenteException extends HistoriaClinicaException {

    public ConsultaInexistenteException(String message) {
        super(message);
    }
}
