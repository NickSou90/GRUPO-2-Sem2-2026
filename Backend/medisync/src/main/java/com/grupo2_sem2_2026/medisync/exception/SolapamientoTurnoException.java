package com.grupo2_sem2_2026.medisync.exception;

/**
 * El consultorio ya está ocupado en la franja horaria o el médico ya tiene
 * un turno superpuesto (RN-03 — TurnoService.darAltaTurno / habilitarTurno);
 * el mensaje indica el conflicto.
 */
public class SolapamientoTurnoException extends TurnoException {

    public SolapamientoTurnoException(String message) {
        super(message);
    }
}
