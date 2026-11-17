package com.grupo2_sem2_2026.medisync.dto;

/**
 * Destinatario de una notificación por canal: correo, token de push
 * (FCM) e identificador para la interfaz (RNF-10 —
 * EnvioNotificacionesExternas.enviarConReintento).
 */
public record DestinatarioDTO(String email, String fcmToken, Long usuarioId) {
}
