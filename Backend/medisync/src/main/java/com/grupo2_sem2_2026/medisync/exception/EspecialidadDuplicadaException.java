package com.grupo2_sem2_2026.medisync.exception;

/**
 * Ya existe una especialidad con ese nombre (RF-25, CU 3.1, Flujo Alt. B —
 * CatalogoService.darAltaEspecialidad).
 */
public class EspecialidadDuplicadaException extends CatalogoException {

    public EspecialidadDuplicadaException(String message) {
        super(message);
    }
}
