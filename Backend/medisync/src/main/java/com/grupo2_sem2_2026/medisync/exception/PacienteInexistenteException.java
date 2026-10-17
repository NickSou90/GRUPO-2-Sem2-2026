package com.grupo2_sem2_2026.medisync.exception;

/**
 * No existe el paciente referenciado en la operación
 * (Diagramas de Secuencia; en el diagrama figura el typo
 * "PacienteInsexistenteException", corregido aquí).
 */
public class PacienteInexistenteException extends RuntimeException {

    public PacienteInexistenteException(String message) {
        super(message);
    }
}
