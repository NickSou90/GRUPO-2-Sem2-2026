package com.grupo2_sem2_2026.medisync.exception;

/**
 * No existe, entre las notificaciones visibles del usuario, la que se quiere
 * borrar de la bandeja (NotificacionService.ocultar). Una notificación ajena
 * también responde así, para no revelar que existe.
 */
public class NotificacionInexistenteException extends RuntimeException {
    public NotificacionInexistenteException(String message) {
        super(message);
    }
}
