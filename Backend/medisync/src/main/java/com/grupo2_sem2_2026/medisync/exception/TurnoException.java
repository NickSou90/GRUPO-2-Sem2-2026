package com.grupo2_sem2_2026.medisync.exception;

/**
 * Base de las excepciones del subsistema de turnos y agenda médica
 * (RF-14, RF-18, RF-20, RF-21, RF-22, RF-24 — firmas.md §4).
 */
public class TurnoException extends RuntimeException {

    public TurnoException(String message) {
        super(message);
    }
}
