package com.grupo2_sem2_2026.medisync.integration;

import com.grupo2_sem2_2026.medisync.dto.DestinatarioDTO;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;

/**
 * Puente con Firebase Cloud Messaging (Documento de Arquitectura §3.3) para
 * notificaciones push al dispositivo del paciente. Opera como mock local
 * (solo registra el envío) hasta que se configuren las credenciales de FCM,
 * igual que {@link ResendIntegration}.
 */
@Component
public class FirebaseMessagingIntegration {

    private static final Logger log = LoggerFactory.getLogger(FirebaseMessagingIntegration.class);

    /**
     * Soporte RF-16/RF-17/RF-35 — Envía la notificación push al dispositivo
     * del destinatario; envío simple sin reintento (RNF-10: el reintento por
     * canal lo aplica NotificacionService.enviarConReintento).
     */
    public void enviarPush(DestinatarioDTO destino, String titulo, String mensaje) {
        log.info("[MOCK FCM] Enviando push al usuario {} con título: '{}'", destino.usuarioId(), titulo);
    }
}
