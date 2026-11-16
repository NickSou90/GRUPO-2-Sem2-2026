package com.grupo2_sem2_2026.medisync.integration;

import com.grupo2_sem2_2026.medisync.exception.FallaServicioCorreoException;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpMethod;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.test.web.client.MockRestServiceServer;
import org.springframework.web.client.RestClient;

import java.io.IOException;

import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.springframework.test.web.client.ExpectedCount.never;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.header;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.jsonPath;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.method;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.requestTo;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withException;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withServerError;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withStatus;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withSuccess;

/**
 * Tests sin red de {@link ResendIntegration} (RF-04, RF-16, RF-17, RF-27 y
 * RF-35), con la API de Resend reemplazada por {@link MockRestServiceServer}.
 */
class ResendIntegrationSinRedTest {

    private static final String API = "https://api.resend.test";
    private static final String REMITENTE = "MediSync <noreply@dominio.test>";

    private RestClient.Builder builder;
    private MockRestServiceServer resend;

    @BeforeEach
    void crearServidor() {
        builder = RestClient.builder();
        resend = MockRestServiceServer.bindTo(builder).build();
    }

    @Test
    void enviaElCorreoConLaClaveElRemitenteYLaIdempotencia() {
        ResendIntegration integracion = new ResendIntegration(builder, API + "/", "re_prueba", REMITENTE);
        resend.expect(requestTo(API + "/emails"))
                .andExpect(method(HttpMethod.POST))
                .andExpect(header("Authorization", "Bearer re_prueba"))
                .andExpect(header("Idempotency-Key", "clave-1"))
                .andExpect(jsonPath("$.from").value(REMITENTE))
                .andExpect(jsonPath("$.to[0]").value("ana@mail.uy"))
                .andExpect(jsonPath("$.subject").value("Asunto"))
                .andExpect(jsonPath("$.html").value("<p>Hola</p>"))
                .andRespond(withSuccess("{\"id\":\"49a3999c\"}", MediaType.APPLICATION_JSON));

        integracion.enviarCorreo("ana@mail.uy", "Asunto", "<p>Hola</p>", "clave-1");

        resend.verify();
    }

    @Test
    void conResponderAAgregaReplyToYSinEllaNoLoManda() {
        ResendIntegration integracion = new ResendIntegration(builder, API, "re_prueba", REMITENTE);
        resend.expect(requestTo(API + "/emails"))
                .andExpect(jsonPath("$.reply_to").value("ana@mail.uy"))
                .andRespond(withSuccess("{\"id\":\"1\"}", MediaType.APPLICATION_JSON));
        resend.expect(requestTo(API + "/emails"))
                .andExpect(jsonPath("$.reply_to").doesNotExist())
                .andRespond(withSuccess("{\"id\":\"2\"}", MediaType.APPLICATION_JSON));

        integracion.enviarCorreo("centro@mail.uy", "Asunto", "<p>Hola</p>", "clave-1", "ana@mail.uy");
        integracion.enviarCorreo("centro@mail.uy", "Asunto", "<p>Hola</p>", "clave-2");

        resend.verify();
    }

    @Test
    void sinClaveNoLlamaAResend() {
        ResendIntegration integracion = new ResendIntegration(builder, API, "", REMITENTE);
        resend.expect(never(), requestTo(API + "/emails"));

        integracion.enviarCorreo("ana@mail.uy", "Asunto", "<p>Hola</p>", "clave-1");

        resend.verify();
    }

    @Test
    void unRechazoDeResendSeTraduceAFallaDeCorreo() {
        ResendIntegration integracion = new ResendIntegration(builder, API, "re_prueba", REMITENTE);
        resend.expect(requestTo(API + "/emails")).andRespond(withStatus(HttpStatus.TOO_MANY_REQUESTS)
                .contentType(MediaType.APPLICATION_JSON).body("{\"name\":\"rate_limit_exceeded\"}"));
        resend.expect(requestTo(API + "/emails")).andRespond(withServerError());

        assertThrows(FallaServicioCorreoException.class,
                () -> integracion.enviarCorreo("ana@mail.uy", "Asunto", "<p>Hola</p>", "clave-1"));
        assertThrows(FallaServicioCorreoException.class,
                () -> integracion.enviarCorreo("ana@mail.uy", "Asunto", "<p>Hola</p>", "clave-2"));
    }

    @Test
    void sinRespuestaDeResendSeTraduceAFallaDeCorreo() {
        ResendIntegration integracion = new ResendIntegration(builder, API, "re_prueba", REMITENTE);
        resend.expect(requestTo(API + "/emails")).andRespond(withException(new IOException("sin red")));

        assertThrows(FallaServicioCorreoException.class,
                () -> integracion.enviarCorreo("ana@mail.uy", "Asunto", "<p>Hola</p>", "clave-1"));
    }
}
