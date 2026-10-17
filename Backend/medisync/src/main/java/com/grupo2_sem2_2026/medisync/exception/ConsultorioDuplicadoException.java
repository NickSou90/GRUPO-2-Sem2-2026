package com.grupo2_sem2_2026.medisync.exception;

/**
 * Ya existe un consultorio con ese número (RF-28, CU 3.4, Flujo Alt. B —
 * CatalogoService.darAltaConsultorio).
 */
public class ConsultorioDuplicadoException extends CatalogoException {

    public ConsultorioDuplicadoException(String message) {
        super(message);
    }
}
