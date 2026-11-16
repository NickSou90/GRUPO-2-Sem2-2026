package com.grupo2_sem2_2026.medisync.exception;

/**
 * No existe la consulta referenciada en la operación (RF-13 —
 * HistoriaClinicaService.obtenerDetalleConsulta).
 */
public class ConsultaInexistenteException extends HistoriaClinicaException {

    public ConsultaInexistenteException(String message) {
        super(message);
    }
}
