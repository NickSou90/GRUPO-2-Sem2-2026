package com.grupo2_sem2_2026.medisync.exception;

/**
 * FCM rechazó el token del dispositivo: ya no está registrado (app
 * desinstalada o token rotado, UNREGISTERED) o está malformado
 * (FirebaseMessagingIntegration). La atrapa el envío con reintento, que la
 * trata como caso especial: da de baja el token en BD y NO reintenta (D4),
 * porque reintentar no arregla un token muerto.
 */
public class TokenFcmInvalidoException extends FallaServicioPushException {

    public TokenFcmInvalidoException(String message) {
        super(message);
    }
}
