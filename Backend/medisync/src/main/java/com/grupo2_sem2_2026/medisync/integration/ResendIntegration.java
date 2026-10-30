package com.grupo2_sem2_2026.medisync.integration;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;

/**
 * Puente con el servicio de correo transaccional (Resend, Documento de
 * Arquitectura §3.3): envíos de activación, recuperación y avisos.
 * En Sprint 1 opera como mock local (sin credenciales ni red externa).
 */
@Component
public class ResendIntegration {

    private static final Logger log = LoggerFactory.getLogger(ResendIntegration.class);

    /**
     * Soporte RF-04/RF-16/RF-17/RF-27/RF-35 — Envía el correo con asunto y cuerpo
     * HTML; envío simple sin reintento (RNF-10: el reintento por canal lo
     * aplica NotificacionService.enviarConReintento).
     */
    public void enviarCorreo(String email, String asunto, String contenidoHtml) {
        log.info("[MOCK Resend] Enviando correo a: '{}' con asunto: '{}'", email, asunto);
    }
}
