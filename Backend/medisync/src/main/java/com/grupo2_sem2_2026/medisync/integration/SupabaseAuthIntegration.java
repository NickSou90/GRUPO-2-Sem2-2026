package com.grupo2_sem2_2026.medisync.integration;

import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.CredencialesInvalidasException;
import com.grupo2_sem2_2026.medisync.exception.CuentaNoActivadaException;
import com.grupo2_sem2_2026.medisync.exception.CuentaYaRegistradaException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.FallaServicioAuthException;
import com.grupo2_sem2_2026.medisync.exception.TokenInvalidoException;
import com.grupo2_sem2_2026.medisync.exception.UsuarioDuplicadoException;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;
import org.springframework.web.client.RestClientResponseException;
import tools.jackson.core.JacksonException;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.ObjectMapper;

import java.net.URI;
import java.util.Base64;
import java.util.Map;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import java.util.function.Supplier;

/**
 * Puente con el servicio de autenticación externo (Supabase Auth, Documento
 * de Arquitectura §3.3). Las credenciales se obtienen de SUPABASE_URL,
 * SUPABASE_ANON_KEY y SUPABASE_SECRET_KEY; no se guardan en el repositorio.
 *
 * <p>La secret key es de administrador (saltea RLS y gestiona cuentas): se usa
 * solo en las operaciones de la API de administración de Auth y nunca sale del
 * backend.</p>
 */
@Component
public class SupabaseAuthIntegration {

    private static final Logger log = LoggerFactory.getLogger(SupabaseAuthIntegration.class);

    /** Lectura del cuerpo de error de Supabase Auth (inmutable y thread-safe). */
    private static final ObjectMapper JSON_MAPPER = new ObjectMapper();

    /** El vencimiento sale de Authentication -> Email OTP Expiration (3600 s) en Supabase. */
    private static final String ENLACE_RECUPERACION_INVALIDO =
            "El enlace de recuperación es inválido, ya fue usado o venció (dura 1 hora). Solicita uno nuevo.";
    private static final String ENLACE_ACTIVACION_INVALIDO =
            "El enlace de activación es inválido, ya fue usado o venció (dura 1 hora). "
                    + "Comunícate con un administrador.";

    private final RestClient restClient;
    private final String supabaseUrl;
    private final String supabaseAnonKey;
    private final String supabaseSecretKey;

    public SupabaseAuthIntegration(
            RestClient.Builder restClientBuilder,
            @Value("${SUPABASE_URL:}") String supabaseUrl,
            @Value("${SUPABASE_ANON_KEY:}") String supabaseAnonKey,
            @Value("${SUPABASE_SECRET_KEY:}") String supabaseSecretKey
    ) {
        this.restClient = restClientBuilder.build();
        this.supabaseSecretKey = supabaseSecretKey;
        this.supabaseUrl = supabaseUrl;
        this.supabaseAnonKey = supabaseAnonKey;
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
                    "La cuenta todavía no fue activada. Actívala desde el enlace enviado a tu correo."
            );
        }
        return new CredencialesInvalidasException("El correo o la contraseña son incorrectos.");
    }

    /**
     * Soporte RF-07 — CU 2.1 Registro de Paciente: crea la cuenta en Supabase
     * con el correo y la contraseña definidos por el paciente.
     *
     * <p>Supabase responde con el usuario en la raíz si exige confirmar el
     * correo, o con una sesión que lo trae en {@code user} si la confirmación
     * está desactivada; se aceptan ambas formas.</p>
     *
     * @throws CuentaYaRegistradaException el correo ya tiene cuenta en Supabase Auth
     * @throws FallaServicioAuthException  Supabase no responde o responde de forma inesperada
     */
    public UUID registrarCuenta(String email, String password) {
        verificarConfiguracion();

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
            throw traducirErrorDeRegistro(exception);
        } catch (RestClientException exception) {
            throw new FallaServicioAuthException(
                    "No fue posible comunicarse con Supabase Auth."
            );
        }

        Map<?, ?> usuarioCreado = response != null && response.get("user") instanceof Map<?, ?> usuario
                ? usuario : response;
        if (usuarioCreado != null && usuarioCreado.get("identities") instanceof List<?> identidades
                && identidades.isEmpty()) {
            throw new CuentaYaRegistradaException("El correo ya está asociado a una cuenta.");
        }
        Object userId = response == null ? null : response.get("id");
        if (userId == null && response != null && response.get("user") instanceof Map<?, ?> usuario) {
            userId = usuario.get("id");
        }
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

    private RuntimeException traducirErrorDeRegistro(RestClientResponseException exception) {
        String codigo = "";
        String mensaje = "";
        try {
            JsonNode cuerpo = JSON_MAPPER.readTree(exception.getResponseBodyAsString());
            codigo = cuerpo.path("error_code").stringValue("");
            mensaje = cuerpo.path("msg").stringValue("");
        } catch (JacksonException cuerpoIlegible) {
            // sin cuerpo legible se informa como falla del servicio
        }
        if ("user_already_exists".equals(codigo) || "email_exists".equals(codigo)) {
            return new CuentaYaRegistradaException("El correo ya está asociado a una cuenta.");
        }
        // El motivo no llega al cliente (RNF-09) pero sí al log: sin él no se distingue un
        // correo rechazado (email_address_invalid) de un límite de envío
        // (over_email_send_rate_limit) o de una contraseña débil (weak_password).
        log.warn("Supabase Auth rechazó el alta: HTTP {} error_code={} msg={}",
                exception.getStatusCode().value(), codigo, mensaje);
        return new FallaServicioAuthException(
                "Supabase Auth rechazó la creación de la cuenta (HTTP "
                        + exception.getStatusCode().value() + ")."
        );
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

    /** Cuenta interna recién creada en Supabase, todavía sin contraseña (RF-27). */
    public record CuentaPendiente(UUID authId, String tokenActivacion) {
    }

    /** Sesión obtenida al canjear un código de un solo uso (RF-04, RF-27). */
    public record SesionDeCodigo(String accessToken, UUID authId) {
    }

    /**
     * Soporte RF-27 — CU 3.3 Alta de Usuarios (pasos 9 y 10): crea la cuenta
     * interna sin contraseña ({@code type=invite} de la API de administración)
     * y devuelve su id y el código de activación de un solo uso. Supabase no
     * envía ningún correo: el enlace lo arma y lo notifica el backend.
     *
     * @throws UsuarioDuplicadoException  el correo ya tiene cuenta en Supabase Auth
     * @throws FallaServicioAuthException Flujo Alt. D — Supabase no responde, responde de forma
     *                                    inesperada o falta la secret key
     */
    public CuentaPendiente crearCuentaSinPassword(String email) {
        Map<String, Object> response = generarInvitacion(email,
                () -> new UsuarioDuplicadoException("El correo ya está asociado a una cuenta."),
                "el alta de la cuenta interna", "la creación de la cuenta");

        UUID authId = uuidDe(campo(response, "id"));
        Object token = campo(response, "hashed_token");
        if (authId == null || !(token instanceof String tokenActivacion) || tokenActivacion.isBlank()) {
            throw new FallaServicioAuthException("Supabase Auth devolvió una cuenta incompleta.");
        }
        return new CuentaPendiente(authId, tokenActivacion);
    }

    /**
     * Soporte RF-27 (D-024) — Genera un código de activación nuevo para una cuenta interna que
     * todavía no se activó. Sobre una cuenta existente sin confirmar, {@code type=invite}
     * reemplaza el código anterior (que deja de servir) y no crea otra cuenta; el canje sigue
     * siendo el de {@link #verificarTokenActivacion(String)}.
     *
     * @throws CuentaYaRegistradaException la cuenta ya está confirmada en Supabase (se activó
     *                                     antes, aunque después se haya dado de baja)
     * @throws FallaServicioAuthException  Supabase no responde, responde de forma inesperada
     *                                     o falta la secret key
     */
    public String regenerarTokenActivacion(String email) {
        Map<String, Object> response = generarInvitacion(email,
                () -> new CuentaYaRegistradaException(
                        "La cuenta ya fue activada: no necesitas un enlace de activación nuevo."),
                "el reenvío de la activación", "el reenvío de la activación");

        Object token = campo(response, "hashed_token");
        if (!(token instanceof String tokenActivacion) || tokenActivacion.isBlank()) {
            throw new FallaServicioAuthException("Supabase Auth no devolvió el código de activación.");
        }
        return tokenActivacion;
    }

    /**
     * {@code generate_link} de tipo {@code invite}. Supabase responde {@code email_exists}
     * solo si la cuenta ya está confirmada; una cuenta sin confirmar recibe un código nuevo.
     */
    private Map<String, Object> generarInvitacion(String email, Supplier<RuntimeException> siYaExiste,
                                                  String operacionLog, String operacionMensaje) {
        verificarConfiguracionAdministracion();
        try {
            return restClient.post()
                    .uri(authUri("/auth/v1/admin/generate_link"))
                    .header("apikey", supabaseSecretKey)
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(Map.of("type", "invite", "email", email))
                    .retrieve()
                    .body(new ParameterizedTypeReference<>() {});
        } catch (RestClientResponseException exception) {
            int status = exception.getStatusCode().value();
            String codigo = codigoDeError(exception);
            if ("email_exists".equals(codigo) || "user_already_exists".equals(codigo)) {
                throw siYaExiste.get();
            }
            log.warn("Supabase Auth rechazó {}: HTTP {} error_code={}", operacionLog, status, codigo);
            throw new FallaServicioAuthException(
                    "Supabase Auth rechazó " + operacionMensaje + " (HTTP " + status + ")."
            );
        } catch (RestClientException exception) {
            throw new FallaServicioAuthException("No fue posible comunicarse con Supabase Auth.");
        }
    }

    /**
     * Soporte RF-27 — Canjea el código de activación por una sesión de la
     * cuenta invitada. El código queda consumido.
     *
     * @throws TokenInvalidoException     código vencido, ya usado o inexistente
     * @throws FallaServicioAuthException Supabase no responde o responde de forma inesperada
     */
    public SesionDeCodigo verificarTokenActivacion(String tokenActivacion) {
        return canjearCodigo("invite", tokenActivacion, ENLACE_ACTIVACION_INVALIDO);
    }

    /**
     * Soporte RF-27 y RF-34 — elimina una cuenta de Supabase Auth: la recién creada cuyo alta
     * local no llegó a guardarse (RF-27, compensación de un error previo) o la del usuario dado
     * de baja, para que su correo pueda volver a registrarse (RF-34). Es de mejor esfuerzo: sin
     * {@code SUPABASE_SECRET_KEY} o ante un error solo se registra una advertencia y no se lanza,
     * para no tapar el error original ni deshacer la baja ya hecha en la base.
     */
    public void eliminarCuenta(UUID authId) {
        if (supabaseSecretKey == null || supabaseSecretKey.isBlank() || supabaseUrl == null || supabaseUrl.isBlank()) {
            log.warn("SUPABASE_SECRET_KEY no configurada: la cuenta de Auth {} debe eliminarse a mano.", authId);
            return;
        }
        try {
            restClient.delete()
                    .uri(authUri("/auth/v1/admin/users/" + authId))
                    .header("apikey", supabaseSecretKey)
                    .header("Authorization", "Bearer " + supabaseSecretKey)
                    .retrieve()
                    .body(String.class); // consumir el cuerpo evita un "Request cancelled" espurio al cerrarlo
        } catch (RestClientResponseException exception) {
            if (exception.getStatusCode().value() != 404) {
                log.warn("Supabase Auth no eliminó la cuenta {} (HTTP {}).", authId, exception.getStatusCode().value());
            }
        } catch (RestClientException exception) {
            log.warn("No fue posible eliminar la cuenta de Auth {}: {}", authId, exception.getMessage());
        }
    }

    /**
     * Id de la sesión de Supabase (claim {@code session_id}) de un access token que
     * acaba de entregar Supabase o que ya verificó la cadena de seguridad. Solo lee el
     * payload: no verifica la firma, así que no debe usarse con tokens de origen
     * desconocido.
     *
     * @return el id, o {@code null} si el token no lo trae o no se puede leer
     */
    public UUID idDeSesion(String accessToken) {
        if (accessToken == null) {
            return null;
        }
        String[] partes = accessToken.split("\\.");
        if (partes.length < 2) {
            return null;
        }
        try {
            byte[] payload = Base64.getUrlDecoder().decode(partes[1]);
            return UUID.fromString(JSON_MAPPER.readTree(payload).path("session_id").stringValue(""));
        } catch (IllegalArgumentException | JacksonException ilegible) {
            return null;
        }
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
        cerrarSesiones(accessToken, "local");
    }

    /**
     * Soporte RF-04 — Cierra todas las sesiones de la cuenta, incluida la del
     * token ({@code scope=global}). Misma idempotencia que {@link #cerrarSesion(String)}.
     *
     * <p>En RF-03 no hace falta: Supabase ya cierra, al cambiar la contraseña,
     * todas las sesiones salvo la del token con que se cambió.</p>
     */
    public void cerrarTodasLasSesiones(String accessToken) {
        cerrarSesiones(accessToken, "global");
    }

    private void cerrarSesiones(String accessToken, String alcance) {
        verificarConfiguracion();
        try {
            restClient.post()
                    .uri(authUri("/auth/v1/logout?scope=" + alcance))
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
     * Soporte RF-03 y RF-04 — Cambia la contraseña de la cuenta dueña del token.
     *
     * @throws DatosInvalidosException    Supabase rechaza la contraseña (débil o igual a la actual)
     * @throws TokenInvalidoException     el token ya no corresponde a una sesión válida
     * @throws FallaServicioAuthException Supabase no responde o responde de forma inesperada
     */
    public void actualizarPassword(String accessToken, String passwordNueva) {
        verificarConfiguracion();
        try {
            restClient.put()
                    .uri(authUri("/auth/v1/user"))
                    .header("apikey", supabaseAnonKey)
                    .header("Authorization", "Bearer " + accessToken)
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(Map.of("password", passwordNueva))
                    .retrieve()
                    .toBodilessEntity();
        } catch (RestClientResponseException exception) {
            throw traducirErrorDeCambioDePassword(exception);
        } catch (RestClientException exception) {
            throw new FallaServicioAuthException("No fue posible comunicarse con Supabase Auth.");
        }
    }

    private RuntimeException traducirErrorDeCambioDePassword(RestClientResponseException exception) {
        int status = exception.getStatusCode().value();
        String codigo = codigoDeError(exception);
        if ("same_password".equals(codigo)) {
            return new DatosInvalidosException("La nueva contraseña debe ser distinta de la actual.");
        }
        if ("weak_password".equals(codigo)) {
            return new DatosInvalidosException("La nueva contraseña no cumple los requisitos mínimos de seguridad.");
        }
        // con "Secure password change" activo, Supabase lo exige si la sesión tiene más de 24 horas
        if ("reauthentication_needed".equals(codigo)) {
            return new DatosInvalidosException(
                    "Por seguridad, cierra sesión y vuelve a ingresar antes de cambiar la contraseña.");
        }
        if (status == 401 || status == 403) {
            return new TokenInvalidoException("La sesión ya no es válida. Vuelve a iniciar sesión.");
        }
        log.warn("Supabase Auth rechazó el cambio de contraseña: HTTP {} error_code={}", status, codigo);
        return new FallaServicioAuthException(
                "Supabase Auth rechazó el cambio de contraseña (HTTP " + status + ")."
        );
    }

    /**
     * Soporte RF-04 (paso 1) — Genera con la API de administración el código de
     * un solo uso para restablecer la contraseña ({@code hashed_token}). Supabase
     * no envía ningún correo: el enlace lo arma y lo notifica el backend.
     *
     * @return vacío si el correo no tiene cuenta (la respuesta al cliente es neutra, RNF-09)
     * @throws FallaServicioAuthException Supabase no responde, responde de forma inesperada
     *                                    o falta la secret key
     */
    public Optional<String> generarTokenRecuperacion(String email) {
        verificarConfiguracionAdministracion();

        Map<String, Object> response;
        try {
            response = restClient.post()
                    .uri(authUri("/auth/v1/admin/generate_link"))
                    .header("apikey", supabaseSecretKey)
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(Map.of("type", "recovery", "email", email))
                    .retrieve()
                    .body(new ParameterizedTypeReference<>() {});
        } catch (RestClientResponseException exception) {
            int status = exception.getStatusCode().value();
            String codigo = codigoDeError(exception);
            if (status == 404 || "user_not_found".equals(codigo)) {
                return Optional.empty();
            }
            log.warn("Supabase Auth rechazó la recuperación de contraseña: HTTP {} error_code={}", status, codigo);
            throw new FallaServicioAuthException(
                    "Supabase Auth rechazó la recuperación de contraseña (HTTP " + status + ")."
            );
        } catch (RestClientException exception) {
            throw new FallaServicioAuthException("No fue posible comunicarse con Supabase Auth.");
        }

        Object token = campo(response, "hashed_token");
        if (!(token instanceof String tokenRecuperacion) || tokenRecuperacion.isBlank()) {
            throw new FallaServicioAuthException("Supabase Auth no devolvió el código de recuperación.");
        }
        return Optional.of(tokenRecuperacion);
    }

    /**
     * Soporte RF-04 (paso 2) — Canjea el código de recuperación por una sesión
     * de la cuenta, con la que después se define la nueva contraseña. El código
     * queda consumido.
     *
     * <p>Supabase responde igual a un código vencido, ya usado o inexistente
     * ({@code otp_expired}), así que los tres se informan con el mismo mensaje.</p>
     *
     * @return access token de la sesión de recuperación
     * @throws TokenInvalidoException     código vencido, ya usado o inexistente
     * @throws FallaServicioAuthException Supabase no responde o responde de forma inesperada
     */
    public String verificarTokenRecuperacion(String tokenRecuperacion) {
        return canjearCodigo("recovery", tokenRecuperacion, ENLACE_RECUPERACION_INVALIDO).accessToken();
    }

    /**
     * Canje de un código de un solo uso ({@code token_hash}) en
     * {@code /auth/v1/verify}. Supabase responde igual a un código vencido, ya
     * usado o inexistente ({@code otp_expired}): cualquier 4xx es enlace inválido.
     */
    private SesionDeCodigo canjearCodigo(String tipo, String tokenHash, String mensajeEnlaceInvalido) {
        verificarConfiguracion();

        Map<String, Object> response;
        try {
            response = restClient.post()
                    .uri(authUri("/auth/v1/verify"))
                    .header("apikey", supabaseAnonKey)
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(Map.of("type", tipo, "token_hash", tokenHash))
                    .retrieve()
                    .body(new ParameterizedTypeReference<>() {});
        } catch (RestClientResponseException exception) {
            int status = exception.getStatusCode().value();
            if (status >= 400 && status < 500) {
                throw new TokenInvalidoException(mensajeEnlaceInvalido);
            }
            throw new FallaServicioAuthException(
                    "Supabase Auth rechazó el enlace (HTTP " + status + ")."
            );
        } catch (RestClientException exception) {
            throw new FallaServicioAuthException("No fue posible comunicarse con Supabase Auth.");
        }

        Object accessToken = response == null ? null : response.get("access_token");
        UUID authId = response != null && response.get("user") instanceof Map<?, ?> usuario
                ? uuidDe(usuario.get("id"))
                : null;
        if (!(accessToken instanceof String access) || access.isBlank() || authId == null) {
            throw new FallaServicioAuthException("Supabase Auth devolvió una sesión incompleta.");
        }
        return new SesionDeCodigo(access, authId);
    }

    /** Campo de la raíz de la respuesta o, si no está, de {@code properties} (forma de algunos clientes). */
    private static Object campo(Map<String, Object> response, String nombre) {
        if (response == null) {
            return null;
        }
        Object valor = response.get(nombre);
        if (valor == null && response.get("properties") instanceof Map<?, ?> propiedades) {
            valor = propiedades.get(nombre);
        }
        return valor;
    }

    private static UUID uuidDe(Object valor) {
        if (!(valor instanceof String texto)) {
            return null;
        }
        try {
            return UUID.fromString(texto);
        } catch (IllegalArgumentException noEsUuid) {
            return null;
        }
    }

    /** {@code error_code} del cuerpo de error de Supabase Auth, o vacío si no viene. */
    private static String codigoDeError(RestClientResponseException exception) {
        try {
            return JSON_MAPPER.readTree(exception.getResponseBodyAsString()).path("error_code").stringValue("");
        } catch (JacksonException cuerpoIlegible) {
            return "";
        }
    }

    private void verificarConfiguracionAdministracion() {
        verificarConfiguracion();
        if (supabaseSecretKey.isBlank()) {
            throw new FallaServicioAuthException(
                    "La integración con Supabase Auth no tiene configurada la secret key."
            );
        }
    }
}
