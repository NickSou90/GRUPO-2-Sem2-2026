package com.grupo2_sem2_2026.medisync.integration;

import org.junit.jupiter.api.Test;
import org.springframework.http.HttpMethod;
import org.springframework.http.HttpStatus;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.test.web.client.MockRestServiceServer;
import org.springframework.web.client.RestClient;

import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.header;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.method;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.requestTo;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withServerError;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withStatus;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withSuccess;

/** RF-34: eliminación de la cuenta de Supabase Auth (sin red). Siempre es de mejor esfuerzo. */
class EliminarCuentaSinRedTest {

    private static final String BASE_URL = "https://proyecto-prueba.supabase.co";
    private static final String CLAVE = "clave-de-servicio";
    private final UUID authId = UUID.randomUUID();

    private MockRestServiceServer servidor;
    private SupabaseAuthIntegration integracion(String clave) {
        RestClient.Builder builder = RestClient.builder();
        servidor = MockRestServiceServer.bindTo(builder).build();
        SupabaseAuthIntegration integracion = new SupabaseAuthIntegration(builder, BASE_URL, "anon");
        ReflectionTestUtils.setField(integracion, "supabaseSecretKey", clave);
        return integracion;
    }

    @Test
    void conClaveDeServicioLlamaALaAdminApiConLosHeaders() {
        SupabaseAuthIntegration integracion = integracion(CLAVE);
        servidor.expect(requestTo(BASE_URL + "/auth/v1/admin/users/" + authId))
                .andExpect(method(HttpMethod.DELETE))
                .andExpect(header("apikey", CLAVE))
                .andExpect(header("Authorization", "Bearer " + CLAVE))
                .andRespond(withSuccess("{}", org.springframework.http.MediaType.APPLICATION_JSON));

        integracion.eliminarCuenta(authId);

        servidor.verify();
    }

    @Test
    void sinClaveDeServicioOmiteLaLlamadaSinFallar() {
        SupabaseAuthIntegration integracion = integracion("");
        assertDoesNotThrow(() -> integracion.eliminarCuenta(authId));
        servidor.verify(); // no se esperaba ninguna petición
    }

    @Test
    void unaCuentaInexistenteNoSePropaga() {
        SupabaseAuthIntegration integracion = integracion(CLAVE);
        servidor.expect(requestTo(BASE_URL + "/auth/v1/admin/users/" + authId)).andRespond(withStatus(HttpStatus.NOT_FOUND));

        assertDoesNotThrow(() -> integracion.eliminarCuenta(authId));
        servidor.verify();
    }

    @Test
    void unErrorDelServicioNoSePropaga() {
        SupabaseAuthIntegration integracion = integracion(CLAVE);
        servidor.expect(requestTo(BASE_URL + "/auth/v1/admin/users/" + authId)).andRespond(withServerError());

        assertDoesNotThrow(() -> integracion.eliminarCuenta(authId));
        servidor.verify();
    }
}
