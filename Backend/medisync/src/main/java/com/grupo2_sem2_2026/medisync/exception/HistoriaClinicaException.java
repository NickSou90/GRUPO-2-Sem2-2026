package com.grupo2_sem2_2026.medisync.exception;

/**
 * Base de las excepciones del subsistema de historia clínica y consultas
 * (RF-12, RF-13, RF-15, RF-16 — firmas.md §5).
 */
public class HistoriaClinicaException extends RuntimeException {

    public HistoriaClinicaException(String message) {
        super(message);
    }
}
