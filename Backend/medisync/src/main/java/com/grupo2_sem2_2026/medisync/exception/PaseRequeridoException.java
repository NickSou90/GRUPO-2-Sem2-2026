package com.grupo2_sem2_2026.medisync.exception;

/**
 * La especialidad exige pase habilitante y el paciente no tiene uno
 * vigente (RN-02 — ReservaService.reservarOrden).
 */
public class PaseRequeridoException extends ReservaException {

    public PaseRequeridoException(String message) {
        super(message);
    }
}
