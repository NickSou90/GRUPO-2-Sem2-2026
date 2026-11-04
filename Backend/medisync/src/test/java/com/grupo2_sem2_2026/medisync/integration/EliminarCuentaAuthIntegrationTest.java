package com.grupo2_sem2_2026.medisync.integration;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfSystemProperty;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.annotation.DirtiesContext;
import org.springframework.web.client.HttpClientErrorException;
import org.springframework.web.client.RestClient;

import java.util.Map;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

/**
 * RF-34 contra Supabase Auth real: la cuenta se crea con la admin API, se elimina con
 * {@link SupabaseAuthIntegration#eliminarCuenta} y deja de existir. Requiere SUPABASE_SECRET_KEY.
 */
// sin clave de Resend: aunque el .env la tenga, los tests nunca mandan correos reales
@SpringBootTest(properties = "RESEND_API_KEY=")
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS)
@EnabledIfSystemProperty(named = "medisync.integration", matches = "true")
class EliminarCuentaAuthIntegrationTest {

    @Autowired
    private SupabaseAuthIntegration supabaseAuthIntegration;

    @Value("${SUPABASE_URL}")
    private String url;

    @Value("${SUPABASE_SECRET_KEY}")
    private String claveServicio;

    @Test
    void eliminaLaCuentaDeAuthYEsIdempotente() {
        RestClient cliente = RestClient.create();
        String email = "delivered+qa.tmp." + UUID.randomUUID().toString().substring(0, 8) + "@resend.dev";
        Map<?, ?> creada = cliente.post().uri(url + "/auth/v1/admin/users")
                .header("apikey", claveServicio).header("Authorization", "Bearer " + claveServicio)
                .header("Content-Type", "application/json")
                .body(Map.of("email", email, "password", "QaMedisync2026!", "email_confirm", true))
                .retrieve().body(Map.class);
        UUID authId = UUID.fromString((String) creada.get("id"));

        supabaseAuthIntegration.eliminarCuenta(authId);

        HttpClientErrorException ausente = assertThrows(HttpClientErrorException.class, () -> cliente.get()
                .uri(url + "/auth/v1/admin/users/" + authId)
                .header("apikey", claveServicio).header("Authorization", "Bearer " + claveServicio)
                .retrieve().toBodilessEntity());
        assertEquals(404, ausente.getStatusCode().value());
        // eliminar una cuenta que ya no existe no es un error
        assertDoesNotThrow(() -> supabaseAuthIntegration.eliminarCuenta(authId));
    }
}
