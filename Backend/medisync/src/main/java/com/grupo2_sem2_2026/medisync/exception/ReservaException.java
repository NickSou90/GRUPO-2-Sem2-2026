package com.grupo2_sem2_2026.medisync.exception;

/**
 * Base de las excepciones del subsistema de reservas, pases y órdenes
 * (RF-08, RF-09, RF-10, RF-11, RF-17, RF-23 — firmas.md §3).
 */
public class ReservaException extends RuntimeException {

    public ReservaException(String message) {
        super(message);
    }
}
