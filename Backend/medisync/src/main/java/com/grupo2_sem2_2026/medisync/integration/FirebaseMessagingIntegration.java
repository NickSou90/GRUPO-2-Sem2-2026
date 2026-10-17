package com.grupo2_sem2_2026.medisync.integration;

import com.grupo2_sem2_2026.medisync.dto.DestinatarioDTO;
import org.springframework.stereotype.Component;

/**
 * Puente con Firebase Cloud Messaging (Documento de Arquitectura §3.3) para
 * notificaciones push al dispositivo del paciente. Implementación pendiente
 * del wiring.
 */
@Component
public class FirebaseMessagingIntegration {

    /**
     * Soporte RF-16/RF-17/RF-35 — Envía la notificación push al dispositivo
     * del destinatario; envío simple sin reintento (RNF-10: el reintento por
     * canal lo aplica NotificacionService.enviarConReintento).
     */
    public void enviarPush(DestinatarioDTO destino, String titulo, String mensaje) {
        throw new UnsupportedOperationException("Sprint 1 — RF-16/RF-17/RF-35");
    }
}
