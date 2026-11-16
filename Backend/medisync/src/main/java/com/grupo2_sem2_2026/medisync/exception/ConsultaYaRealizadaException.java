package com.grupo2_sem2_2026.medisync.exception;

/**
 * La reserva ya tiene su consulta registrada, y por eso ya está realizada
 * (RF-15 y RF-16 — HistoriaClinicaService.registrarConsulta).
 */
public class ConsultaYaRealizadaException extends HistoriaClinicaException {

    public ConsultaYaRealizadaException(String message) {
        super(message);
    }
}
