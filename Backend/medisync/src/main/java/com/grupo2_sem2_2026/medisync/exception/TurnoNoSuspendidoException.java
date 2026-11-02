package com.grupo2_sem2_2026.medisync.exception;

/**
 * Se intentó habilitar un turno semanal que no está suspendido
 * (RF-22 — TurnoService.habilitarTurno).
 */
public class TurnoNoSuspendidoException extends TurnoException {

    public TurnoNoSuspendidoException(String message) {
        super(message);
    }
}
