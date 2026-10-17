package com.grupo2_sem2_2026.medisync.integration;

import org.springframework.stereotype.Component;

/**
 * Puente con el servicio de correo transaccional (Resend, Documento de
 * Arquitectura §3.3): envíos de activación, recuperación y avisos.
 * Implementación pendiente del wiring.
 */
@Component
public class ResendIntegration {

    /**
     * Soporte RF-04/RF-16/RF-17/RF-27/RF-35 — Envía el correo con asunto y cuerpo
     * HTML; envío simple sin reintento (RNF-10: el reintento por canal lo
     * aplica NotificacionService.enviarConReintento).
     */
    public void enviarCorreo(String email, String asunto, String contenidoHtml) {
        throw new UnsupportedOperationException("Sprint 1 — RF-04/RF-16/RF-17/RF-27/RF-35");
    }
}
