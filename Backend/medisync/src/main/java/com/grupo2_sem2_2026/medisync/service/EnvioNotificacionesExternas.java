package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.config.NotificacionesAsyncConfig;
import com.grupo2_sem2_2026.medisync.dto.DestinatarioDTO;
import com.grupo2_sem2_2026.medisync.exception.TokenFcmInvalidoException;
import com.grupo2_sem2_2026.medisync.integration.FirebaseMessagingIntegration;
import com.grupo2_sem2_2026.medisync.integration.ResendIntegration;
import com.grupo2_sem2_2026.medisync.model.CanalNotificacion;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Component;

import java.time.Duration;
import java.util.UUID;

/**
 * Envío por los canales externos (correo y push) en un hilo secundario, con
 * reintento por canal (RNF-10, Documento de Arquitectura §6). Vive fuera de
 * {@link NotificacionService} porque {@code @Async} solo actúa cuando el
 * método se llama desde otro bean.
 *
 * <p>Una falla se registra en el log y no se propaga: el evento de negocio
 * que disparó la notificación ya quedó confirmado.</p>
 */
@Component
public class EnvioNotificacionesExternas {

    private static final Logger log = LoggerFactory.getLogger(EnvioNotificacionesExternas.class);
    private static final int INTENTOS = 2;

    private final ResendIntegration resendIntegration;
    private final FirebaseMessagingIntegration firebaseIntegration;
    private final TokenFcmService tokenFcmService;

    /** Espera antes de reintentar (da margen si Resend respondió 429); reemplazable solo desde los tests. */
    private Duration pausaEntreIntentos = Duration.ofSeconds(2);

    public EnvioNotificacionesExternas(ResendIntegration resendIntegration,
                                       FirebaseMessagingIntegration firebaseIntegration,
                                       TokenFcmService tokenFcmService) {
        this.resendIntegration = resendIntegration;
        this.firebaseIntegration = firebaseIntegration;
        this.tokenFcmService = tokenFcmService;
    }

    void setPausaEntreIntentos(Duration pausaEntreIntentos) {
        this.pausaEntreIntentos = pausaEntreIntentos;
    }

    /** Correo por Resend; todos los intentos usan la misma clave de idempotencia. */
    @Async(NotificacionesAsyncConfig.EJECUTOR_NOTIFICACIONES)
    public void enviarCorreo(String email, String asunto, String contenidoHtml) {
        String claveIdempotencia = UUID.randomUUID().toString();
        enviarConReintento(CanalNotificacion.CORREO, asunto,
                () -> resendIntegration.enviarCorreo(email, asunto, contenidoHtml, claveIdempotencia), null);
    }

    /** Correo por Resend que, si el destinatario responde, le contesta a {@code responderA}. */
    @Async(NotificacionesAsyncConfig.EJECUTOR_NOTIFICACIONES)
    public void enviarCorreo(String email, String asunto, String contenidoHtml, String responderA) {
        String claveIdempotencia = UUID.randomUUID().toString();
        enviarConReintento(CanalNotificacion.CORREO, asunto,
                () -> resendIntegration.enviarCorreo(email, asunto, contenidoHtml, claveIdempotencia, responderA), null);
    }

    /** Push por Firebase Cloud Messaging al dispositivo del paciente. */
    @Async(NotificacionesAsyncConfig.EJECUTOR_NOTIFICACIONES)
    public void enviarPush(DestinatarioDTO destino, String titulo, String mensaje) {
        enviarConReintento(CanalNotificacion.PUSH, titulo,
                () -> firebaseIntegration.enviarPush(destino, titulo, mensaje), destino);
    }

    /**
     * RNF-10 — Reintenta al menos una vez antes de registrar el fallo.
     *
     * <p>{@code destino} es el destinatario del push (null en el canal correo):
     * si FCM rechaza el token ({@link TokenFcmInvalidoException}, D4) se da de
     * baja en BD y NO se reintenta, porque reintentar no arregla un token
     * muerto; cualquier otra falla conserva el reintento.</p>
     */
    private void enviarConReintento(CanalNotificacion canal, String asunto, Runnable envio, DestinatarioDTO destino) {
        for (int intento = 1; intento <= INTENTOS; intento++) {
            try {
                envio.run();
                return;
            } catch (TokenFcmInvalidoException tokenMuerto) {
                log.info("Token FCM no registrado, se da de baja: intento {}/{}", intento, INTENTOS);
                if (destino != null && destino.fcmToken() != null) {
                    try {
                        tokenFcmService.eliminarToken(destino.fcmToken());
                    } catch (RuntimeException falloDeBaja) {
                        // la baja es best-effort, igual que el envío: no tapa el log de cierre del canal
                        log.warn("No se pudo dar de baja el token FCM: {}", falloDeBaja.getMessage());
                    }
                }
                return; // reintentar no arregla un token muerto
            } catch (RuntimeException e) {
                log.warn("Falló el envío por {} de '{}' (intento {}/{}): {}",
                        canal, asunto, intento, INTENTOS, e.getMessage());
                if (intento < INTENTOS && !esperar()) {
                    break;
                }
            }
        }
        log.error("No se pudo enviar la notificación por {} con asunto '{}'", canal, asunto);
    }

    /** @return false si el hilo fue interrumpido (el backend se está apagando) */
    private boolean esperar() {
        try {
            Thread.sleep(pausaEntreIntentos.toMillis());
            return true;
        } catch (InterruptedException interrumpido) {
            Thread.currentThread().interrupt();
            return false;
        }
    }
}
