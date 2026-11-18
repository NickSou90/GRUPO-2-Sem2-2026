package com.grupo2_sem2_2026.medisync.exception;

/**
 * FCM no respondió o rechazó el envío de un push por una causa distinta a un
 * token muerto (FirebaseMessagingIntegration). La atrapa el envío con
 * reintento (RNF-10): nunca llega al cliente.
 */
public class FallaServicioPushException extends RuntimeException {

    public FallaServicioPushException(String message) {
        super(message);
    }
}
