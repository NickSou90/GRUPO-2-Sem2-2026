package com.grupo2_sem2_2026.medisync.integration;

import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.FallaServicioAuthException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;
import org.springframework.web.client.RestClientResponseException;

import java.net.URI;
import java.util.Map;
import java.util.UUID;

/**
 * Puente con el servicio de autenticación externo (Supabase Auth, Documento
 * de Arquitectura §3.3). Las credenciales se obtienen de SUPABASE_URL y
 * SUPABASE_ANON_KEY; no se guardan en el repositorio.
 */
@Component
public class SupabaseAuthIntegration {

    private final RestClient restClient;
    private final String supabaseUrl;
    private final String supabaseAnonKey;

    public SupabaseAuthIntegration(
            RestClient.Builder restClientBuilder,
            @Value("${SUPABASE_URL:}") String supabaseUrl,
            @Value("${SUPABASE_ANON_KEY:}") String supabaseAnonKey
    ) {
        this.restClient = restClientBuilder.build();
        this.supabaseUrl = supabaseUrl;
        this.supabaseAnonKey = supabaseAnonKey;
    }

    /**
     * Soporte RF-07 — CU 2.1 Registro de Paciente: crea la cuenta en Supabase
     * con el correo y la contraseña definidos por el paciente.
     */
    public UUID registrarCuenta(String email, String password) {
        if (supabaseUrl.isBlank() || supabaseAnonKey.isBlank()) {
            throw new FallaServicioAuthException(
                    "La integración con Supabase Auth no está configurada."
            );
        }

        Map<String, Object> response;
        try {
            response = restClient.post()
                    .uri(signupUri())
                    .header("apikey", supabaseAnonKey)
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(Map.of("email", email, "password", password))
                    .retrieve()
                    .body(new ParameterizedTypeReference<>() {});
        } catch (RestClientResponseException exception) {
            throw new FallaServicioAuthException(
                    "Supabase Auth rechazó la creación de la cuenta (HTTP "
                            + exception.getStatusCode().value() + ")."
            );
        } catch (RestClientException exception) {
            throw new FallaServicioAuthException(
                    "No fue posible comunicarse con Supabase Auth."
            );
        }

        Object userId = response == null ? null : response.get("id");
        if (!(userId instanceof String userIdString) || userIdString.isBlank()) {
            throw new FallaServicioAuthException(
                    "Supabase Auth no devolvió el identificador de la cuenta."
            );
        }
        try {
            return UUID.fromString(userIdString);
        } catch (IllegalArgumentException exception) {
            throw new FallaServicioAuthException(
                    "Supabase Auth devolvió un identificador de cuenta inválido."
            );
        }
    }

    private URI signupUri() {
        String baseUrl = supabaseUrl.endsWith("/")
                ? supabaseUrl.substring(0, supabaseUrl.length() - 1)
                : supabaseUrl;
        try {
            URI uri = URI.create(baseUrl + "/auth/v1/signup");
            if (!"https".equalsIgnoreCase(uri.getScheme()) || uri.getHost() == null) {
                throw new IllegalArgumentException("URL inválida");
            }
            return uri;
        } catch (IllegalArgumentException exception) {
            throw new FallaServicioAuthException("La URL de Supabase Auth no es válida.");
        }
    }

    /**
     * Soporte RF-27 — CU 3.3 Alta de Usuarios: crea la cuenta interna sin
     * contraseña y devuelve el enlace de activación de un solo uso; la cuenta
     * queda inactiva (activo=false) hasta que el usuario la active.
     */
    public String crearCuentaSinPassword(String email) {
        throw new UnsupportedOperationException("Sprint 1 — RF-27");
    }

    /**
     * Soporte a AuthService.validarSesion — valida el JWT de Supabase (firma
     * y expiración) y arma la sesión con el perfil del usuario.
     */
    public SesionDTO validarToken(String supabaseToken) {
        throw new UnsupportedOperationException("Sprint 1 — soporte AuthService.validarSesion");
    }
}
