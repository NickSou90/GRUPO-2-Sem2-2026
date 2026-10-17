package com.grupo2_sem2_2026.medisync.exception;

/**
 * Ya existe un paciente registrado con esa cédula (RF-26, CU 3.2 —
 * CatalogoService.darAltaPaciente).
 */
public class PacienteDuplicadoException extends CatalogoException {

    public PacienteDuplicadoException(String message) {
        super(message);
    }
}
