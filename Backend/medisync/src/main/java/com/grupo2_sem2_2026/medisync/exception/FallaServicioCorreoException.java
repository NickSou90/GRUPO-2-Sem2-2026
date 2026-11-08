package com.grupo2_sem2_2026.medisync.exception;

/**
 * Resend no respondió o rechazó el envío de un correo (ResendIntegration).
 * La atrapa el envío con reintento (RNF-10): nunca llega al cliente.
 */
public class FallaServicioCorreoException extends RuntimeException {

    public FallaServicioCorreoException(String message) {
        super(message);
    }
}
