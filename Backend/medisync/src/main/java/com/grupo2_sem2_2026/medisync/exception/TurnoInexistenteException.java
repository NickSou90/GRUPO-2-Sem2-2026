package com.grupo2_sem2_2026.medisync.exception;

/**
 * No existe el turno referenciado en la operación, o el turno no está
 * disponible para la fecha indicada (compartida: RF-08, RF-21, RF-22 —
 * ReservaService / TurnoService).
 */
public class TurnoInexistenteException extends RuntimeException {

    public TurnoInexistenteException(String message) {
        super(message);
    }
}
