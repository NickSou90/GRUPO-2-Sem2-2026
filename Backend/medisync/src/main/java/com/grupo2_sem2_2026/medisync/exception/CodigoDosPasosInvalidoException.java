package com.grupo2_sem2_2026.medisync.exception;

/**
 * Código de verificación en dos pasos faltante, incorrecto, vencido, ya usado o con
 * los intentos agotados (400). El mensaje le dice al usuario qué hacer.
 */
public class CodigoDosPasosInvalidoException extends RuntimeException {
    public CodigoDosPasosInvalidoException(String message) {
        super(message);
    }
}
