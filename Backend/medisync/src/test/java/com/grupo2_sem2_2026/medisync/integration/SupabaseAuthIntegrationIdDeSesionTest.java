package com.grupo2_sem2_2026.medisync.integration;

import static org.assertj.core.api.Assertions.assertThat;

import java.nio.charset.StandardCharsets;
import java.util.Base64;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.web.client.RestClient;

/** Lectura del claim {@code session_id} de un access token (verificación en dos pasos). */
class SupabaseAuthIntegrationIdDeSesionTest {

    private final SupabaseAuthIntegration integracion =
            new SupabaseAuthIntegration(RestClient.builder(), "https://proyecto-prueba.supabase.co", "anon", "secret");

    @Test
    void leeElSessionIdDelPayload() {
        UUID sesion = UUID.fromString("5f0c2d1e-7a3b-4c9d-8e1f-2a3b4c5d6e7f");

        assertThat(integracion.idDeSesion(token("{\"sub\":\"x\",\"session_id\":\"" + sesion + "\"}"))).isEqualTo(sesion);
    }

    @Test
    void tokenSinSessionIdIlegibleONuloDevuelveNull() {
        assertThat(integracion.idDeSesion(token("{\"sub\":\"x\"}"))).isNull();
        assertThat(integracion.idDeSesion(token("no es json"))).isNull();
        assertThat(integracion.idDeSesion("sin-puntos")).isNull();
        assertThat(integracion.idDeSesion("a.%%%.c")).isNull();
        assertThat(integracion.idDeSesion(null)).isNull();
    }

    private static String token(String payload) {
        Base64.Encoder b64 = Base64.getUrlEncoder().withoutPadding();
        return b64.encodeToString("{\"alg\":\"ES256\"}".getBytes(StandardCharsets.UTF_8)) + "."
                + b64.encodeToString(payload.getBytes(StandardCharsets.UTF_8)) + ".firma";
    }
}
