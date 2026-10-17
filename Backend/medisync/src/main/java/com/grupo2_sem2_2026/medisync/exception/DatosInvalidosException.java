package com.grupo2_sem2_2026.medisync.exception;

/**
 * Algún campo recibido tiene formato inválido o está incompleto — puede
 * ser lanzada por cualquier servicio (firmas.md, compartida por todos
 * los subsistemas).
 */
public class DatosInvalidosException extends RuntimeException {

    public DatosInvalidosException(String message) {
        super(message);
    }
}
