package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.DestinatarioDTO;
import com.grupo2_sem2_2026.medisync.integration.ResendIntegration;
import com.grupo2_sem2_2026.medisync.model.CanalNotificacion;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;

/**
 * Notificaciones por los tres canales (correo Resend, push Firebase e
 * interfaz), con las integraciones externas aisladas en la capa de
 * integraciones. Soporta RF-04, RF-16, RF-17, RF-27 y RF-35; RNF-10: envío
 * ≤ 5 min desde el evento con al menos 1 reintento por canal.
 */
@Service
public class NotificacionService {

    private final ResendIntegration resendIntegration;

    public NotificacionService(ResendIntegration resendIntegration) {
        this.resendIntegration = resendIntegration;
    }

    /** RF-16 — Aviso al paciente de que su consulta fue cargada en la historia clínica (3 canales). */
    public void notificarConsultaDisponible(Long pacienteId, Long consultaId) {
        throw new UnsupportedOperationException("Sprint 1 — RF-16 (soporte)");
    }

    /** RF-27 — Correo con el enlace de activación de un solo uso (cuenta sin contraseña). */
    public void enviarCorreoActivacion(String email, String enlaceActivacion) {
        String asunto = "Activación de cuenta - MediSync";
        String enlaceEscapado = enlaceActivacion != null ? enlaceActivacion.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;") : "";
        String contenidoHtml = "<p>Bienvenido/a a MediSync.</p>"
                + "<p>Para activar tu cuenta, ingresa al siguiente enlace:</p>"
                + "<p><a href=\"" + enlaceEscapado + "\">Activar mi cuenta</a></p>";
        resendIntegration.enviarCorreo(email, asunto, contenidoHtml);
    }

    /** RF-04 — Correo con el enlace de recuperación de contraseña. */
    public void enviarCorreoRecuperacion(String email, String enlaceRecuperacion) {
        throw new UnsupportedOperationException("Sprint 1 — RF-04 (soporte)");
    }

    /** RF-35 (individual) — Recordatorio de una reserva a 48 hs de la consulta (3 canales). */
    public void notificarRecordatorio(Long reservaId) {
        throw new UnsupportedOperationException("Sprint 1 — RF-35");
    }

    /** Soporte RF-17 — Aviso al paciente de que se otorgó un pase a su nombre (3 canales). */
    public void notificarPaseOtorgado(Long pacienteId, Long paseId) {
        throw new UnsupportedOperationException("Sprint 1 — RF-17 (soporte)");
    }

    /**
     * RF-35 (job programado) — Detecta periódicamente las reservas cuya consulta
     * se aproxima (48 hs) y dispara los recordatorios pendientes.
     * Limitación de Render: tareas pausadas tras 15 min sin tráfico.
     */
    @Scheduled(cron = "0 */15 * * * *")
    public void procesarRecordatoriosPendientes() {
        throw new UnsupportedOperationException("Sprint 1 — RF-35");
    }

    /** RNF-10 — Envío con reintento por canal antes de registrar el fallo. */
    private void enviarConReintento(CanalNotificacion canal, DestinatarioDTO destino, String mensaje) {
        throw new UnsupportedOperationException("Sprint 1 — RNF-10");
    }
}
