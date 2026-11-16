package com.grupo2_sem2_2026.medisync.integration;

import com.grupo2_sem2_2026.medisync.exception.FallaServicioCorreoException;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;
import org.springframework.web.client.RestClientResponseException;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Puente con el servicio de correo transaccional (Resend, Documento de
 * Arquitectura §3.3 y §4.4): envíos de activación, recuperación y avisos.
 * Usa la API REST de Resend ({@code POST /emails}); el plan gratuito de Render
 * no permite SMTP.
 *
 * <p>La clave sale de RESEND_API_KEY y el remitente de RESEND_FROM (debe ser
 * de un dominio verificado en Resend). Sin clave opera como mock: solo registra
 * el envío en el log, así se puede trabajar en local y correr los tests sin
 * mandar correos reales.</p>
 */
@Component
public class ResendIntegration {

    private static final Logger log = LoggerFactory.getLogger(ResendIntegration.class);

    private final RestClient restClient;
    private final String apiUrl;
    private final String apiKey;
    private final String remitente;

    public ResendIntegration(
            RestClient.Builder restClientBuilder,
            @Value("${RESEND_API_URL:https://api.resend.com}") String apiUrl,
            @Value("${RESEND_API_KEY:}") String apiKey,
            @Value("${RESEND_FROM:MediSync <noreply@matute.uk>}") String remitente
    ) {
        this.restClient = restClientBuilder.build();
        this.apiUrl = apiUrl.endsWith("/") ? apiUrl.substring(0, apiUrl.length() - 1) : apiUrl;
        this.apiKey = apiKey;
        this.remitente = remitente;
    }

    /**
     * Soporte RF-04/RF-16/RF-17/RF-27/RF-35 — Envía el correo con asunto y cuerpo
     * HTML; un solo intento (RNF-10: el reintento lo aplica EnvioNotificacionesExternas).
     *
     * @param claveIdempotencia la misma en cada reintento de un correo: si un intento
     *                          llegó a Resend pero la respuesta se perdió, el reintento
     *                          no genera un correo duplicado
     * @throws FallaServicioCorreoException Resend no responde o rechaza el envío
     */
    public void enviarCorreo(String email, String asunto, String contenidoHtml, String claveIdempotencia) {
        enviarCorreo(email, asunto, contenidoHtml, claveIdempotencia, null);
    }

    /**
     * Igual que {@link #enviarCorreo(String, String, String, String)}, con la
     * dirección a la que va la respuesta si el destinatario contesta el correo
     * (formulario de contacto: el centro le responde directo a quien escribió).
     *
     * @param responderA dirección de respuesta; {@code null} para usar el remitente
     */
    public void enviarCorreo(String email, String asunto, String contenidoHtml, String claveIdempotencia,
                             String responderA) {
        if (apiKey == null || apiKey.isBlank()) {
            log.info("[MOCK Resend] Enviando correo a: '{}' con asunto: '{}'", email, asunto);
            // El cuerpo puede traer enlaces de un solo uso (recuperación, activación): solo en DEBUG,
            // apagado por defecto. Para probar en local:
            // logging.level.com.grupo2_sem2_2026.medisync.integration.ResendIntegration=DEBUG
            log.debug("[MOCK Resend] Cuerpo del correo a '{}':\n{}", email, contenidoHtml);
            return;
        }

        Map<String, Object> cuerpo = new LinkedHashMap<>();
        cuerpo.put("from", remitente);
        cuerpo.put("to", List.of(email));
        cuerpo.put("subject", asunto);
        cuerpo.put("html", contenidoHtml);
        if (responderA != null && !responderA.isBlank()) {
            cuerpo.put("reply_to", responderA);
        }

        Map<String, Object> respuesta;
        try {
            respuesta = restClient.post()
                    .uri(apiUrl + "/emails")
                    .header("Authorization", "Bearer " + apiKey)
                    .header("Idempotency-Key", claveIdempotencia)
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(cuerpo)
                    .retrieve()
                    .body(new ParameterizedTypeReference<>() {});
        } catch (RestClientResponseException rechazo) {
            // 4xx: clave, remitente o datos inválidos; 429: límite de envíos; 5xx: falla de Resend
            throw new FallaServicioCorreoException(
                    "Resend rechazó el correo (HTTP " + rechazo.getStatusCode().value() + "): "
                            + rechazo.getResponseBodyAsString());
        } catch (RestClientException sinRespuesta) {
            throw new FallaServicioCorreoException("No fue posible comunicarse con Resend.");
        }
        // el correo del destinatario no va al log en INFO (dato personal, Ley 18.331)
        log.info("Correo '{}' enviado por Resend (id {})", asunto, respuesta == null ? null : respuesta.get("id"));
    }
}
