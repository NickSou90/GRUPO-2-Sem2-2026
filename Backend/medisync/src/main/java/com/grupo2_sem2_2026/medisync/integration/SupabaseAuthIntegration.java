package com.grupo2_sem2_2026.medisync.integration;

import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.CredencialesInvalidasException;
import com.grupo2_sem2_2026.medisync.exception.CuentaNoActivadaException;
import com.grupo2_sem2_2026.medisync.exception.FallaServicioAuthException;
import com.grupo2_sem2_2026.medisync.exception.TokenExpiradoException;
import com.grupo2_sem2_2026.medisync.exception.TokenInvalidoException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.http.MediaType;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtException;
import org.springframework.security.oauth2.jwt.JwtValidationException;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;
import org.springframework.web.client.RestClientResponseException;
import tools.jackson.core.JacksonException;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.ObjectMapper;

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

    /** Lectura del cuerpo de error de Supabase Auth (inmutable y thread-safe). */
    private static final ObjectMapper JSON_MAPPER = new ObjectMapper();

    private final RestClient restClient;
    private final String supabaseUrl;
    private final String supabaseAnonKey;
    private final JwtDecoder supabaseJwtDecoder;

    public SupabaseAuthIntegration(
            RestClient.Builder restClientBuilder,
            @Value("${SUPABASE_URL:}") String supabaseUrl,
            @Value("${SUPABASE_ANON_KEY:}") String supabaseAnonKey,
            JwtDecoder supabaseJwtDecoder
    ) {
        this.restClient = restClientBuilder.build();
        this.supabaseUrl = supabaseUrl;
        this.supabaseAnonKey = supabaseAnonKey;
        this.supabaseJwtDecoder = supabaseJwtDecoder;
    }

    /**
     * Soporte RF-01 — CU 1.1 Iniciar Sesión (pasos 4 y 5): valida las
     * credenciales contra Supabase Auth (grant {@code password}).
     *
     * <p>La sesión devuelta trae los tokens de Supabase y, en
     * {@code usuarioId}, el identificador de la cuenta en Supabase
     * ({@code auth_id}); el perfil y el nombre los completa AuthService
     * desde la base.</p>
     *
     * @throws CredencialesInvalidasException Flujo Alt. A — correo o contraseña incorrectos
     * @throws CuentaNoActivadaException      Flujo Alt. B — la cuenta no confirmó su correo
     * @throws FallaServicioAuthException     Supabase no responde o responde de forma inesperada
     */
    public SesionDTO iniciarSesion(String email, String password) {
        verificarConfiguracion();

        Map<String, Object> response;
        try {
            response = restClient.post()
                    .uri(authUri("/auth/v1/token?grant_type=password"))
                    .header("apikey", supabaseAnonKey)
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(Map.of("email", email, "password", password))
                    .retrieve()
                    .body(new ParameterizedTypeReference<>() {});
        } catch (RestClientResponseException exception) {
            throw traducirErrorDeLogin(exception);
        } catch (RestClientException exception) {
            throw new FallaServicioAuthException("No fue posible comunicarse con Supabase Auth.");
        }

        Object accessToken = response == null ? null : response.get("access_token");
        Object refreshToken = response == null ? null : response.get("refresh_token");
        Object usuario = response == null ? null : response.get("user");
        if (!(accessToken instanceof String access) || access.isBlank()
                || !(usuario instanceof Map<?, ?> datosUsuario)
                || !(datosUsuario.get("id") instanceof String authId) || authId.isBlank()) {
            throw new FallaServicioAuthException("Supabase Auth devolvió una sesión incompleta.");
        }
        Object emailCuenta = datosUsuario.get("email");
        return new SesionDTO(
                access,
                refreshToken instanceof String refresh ? refresh : null,
                authId,
                emailCuenta instanceof String correo ? correo : email,
                null,
                null
        );
    }

    /**
     * Supabase responde 400 tanto a credenciales incorrectas como a cuentas sin
     * confirmar; se distinguen por {@code error_code} (o por el texto, en
     * versiones de Supabase Auth que todavía no lo envían).
     */
    private RuntimeException traducirErrorDeLogin(RestClientResponseException exception) {
        int status = exception.getStatusCode().value();
        if (status != 400 && status != 401) {
            return new FallaServicioAuthException(
                    "Supabase Auth rechazó el inicio de sesión (HTTP " + status + ")."
            );
        }
        String codigo = "";
        String mensaje = "";
        try {
            JsonNode cuerpo = JSON_MAPPER.readTree(exception.getResponseBodyAsString());
            codigo = cuerpo.path("error_code").stringValue("");
            mensaje = cuerpo.path("msg").stringValue(cuerpo.path("error_description").stringValue(""));
        } catch (JacksonException cuerpoIlegible) {
            // sin cuerpo legible se trata como credenciales inválidas (mensaje genérico, RNF-09)
        }
        if ("email_not_confirmed".equals(codigo) || mensaje.toLowerCase().contains("not confirmed")) {
            return new CuentaNoActivadaException(
                    "La cuenta todavía no fue activada. Actívela desde el enlace enviado a su correo."
            );
        }
        return new CredencialesInvalidasException("El correo o la contraseña son incorrectos.");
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
        return authUri("/auth/v1/signup");
    }

    private void verificarConfiguracion() {
        if (supabaseUrl.isBlank() || supabaseAnonKey.isBlank()) {
            throw new FallaServicioAuthException(
                    "La integración con Supabase Auth no está configurada."
            );
        }
    }

    private URI authUri(String ruta) {
        String baseUrl = supabaseUrl.endsWith("/")
                ? supabaseUrl.substring(0, supabaseUrl.length() - 1)
                : supabaseUrl;
        try {
            URI uri = URI.create(baseUrl + ruta);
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
     * Soporte RF-02 — Cerrar sesión: revoca en Supabase la sesión del token
     * ({@code scope=local}: solo la de este dispositivo). Supabase borra la
     * sesión y sus refresh tokens; a partir de ahí el access token deja de
     * autenticar porque su {@code session_id} ya no existe (SesionAuthRepository).
     *
     * <p>Es idempotente: si Supabase responde que el token ya no es válido, la
     * sesión ya estaba cerrada y no se informa error.</p>
     *
     * @throws FallaServicioAuthException Supabase no responde o responde de forma inesperada
     */
    public void cerrarSesion(String accessToken) {
        verificarConfiguracion();
        try {
            restClient.post()
                    .uri(authUri("/auth/v1/logout?scope=local"))
                    .header("apikey", supabaseAnonKey)
                    .header("Authorization", "Bearer " + accessToken)
                    .retrieve()
                    .toBodilessEntity();
        } catch (RestClientResponseException exception) {
            int status = exception.getStatusCode().value();
            if (status == 401 || status == 403 || status == 404) {
                return;
            }
            throw new FallaServicioAuthException(
                    "Supabase Auth rechazó el cierre de sesión (HTTP " + status + ")."
            );
        } catch (RestClientException exception) {
            throw new FallaServicioAuthException("No fue posible comunicarse con Supabase Auth.");
        }
    }

    /**
     * Soporte a AuthService.validarSesion — valida el JWT de Supabase (firma
     * contra el JWKS, emisor, audiencia y expiración; ver SupabaseJwtConfig).
     *
     * <p>Devuelve el JWT verificado: su {@code sub} es el {@code auth_id} de la
     * cuenta y su {@code session_id} la sesión de Supabase. El perfil lo
     * resuelve AuthService desde la base, no desde un claim (deuda D-008).</p>
     *
     * @throws TokenExpiradoException token vencido
     * @throws TokenInvalidoException firma, emisor o audiencia inválidos, o token ilegible
     */
    public Jwt validarToken(String supabaseToken) {
        Jwt jwt;
        try {
            jwt = supabaseJwtDecoder.decode(supabaseToken);
        } catch (JwtValidationException invalido) {
            boolean vencido = invalido.getErrors().stream()
                    .anyMatch(error -> error.getDescription() != null
                            && error.getDescription().toLowerCase().contains("expired"));
            if (vencido) {
                throw new TokenExpiradoException("El token de sesión está vencido.");
            }
            throw new TokenInvalidoException("El token de sesión no es válido.");
        } catch (JwtException ilegible) {
            throw new TokenInvalidoException("El token de sesión no es válido.");
        }
        return jwt;
    }
}
