package com.grupo2_sem2_2026.medisync.exception;

/**
 * La consulta se realizó hace más de los días permitidos para otorgar pases a partir de
 * ella (CU 5.1 / CU 5.2 — OtorgadorDePases). Responde 409.
 */
public class PaseFueraDePlazoException extends HistoriaClinicaException {

    public PaseFueraDePlazoException(String message) {
        super(message);
    }
}
