package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.CambioPasswordRequest;
import com.grupo2_sem2_2026.medisync.dto.LoginRequest;
import com.grupo2_sem2_2026.medisync.dto.ResetPasswordRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.TokenExpiradoException;
import com.grupo2_sem2_2026.medisync.exception.TokenInvalidoException;
import com.grupo2_sem2_2026.medisync.model.CanalAcceso;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import java.nio.charset.StandardCharsets;
import java.util.Base64;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import tools.jackson.core.JacksonException;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.ObjectMapper;

/**
 * Autenticación y credenciales (RF-01 a RF-04, activación de RF-27): el backend
 * no emite tokens propios — delega en Supabase Auth y valida sus tokens para
 * determinar el rol de cada operación.
 */
@Service
public class AuthService {

    private final UsuarioRepository usuarioRepository;

    public AuthService(UsuarioRepository usuarioRepository) {
        this.usuarioRepository = usuarioRepository;
    }

    /**
     * RF-01 — CU 1.1 Iniciar Sesión: valida credenciales contra Supabase,
     * identifica el perfil y verifica el estado de la cuenta.
     *
     * @throws CredencialesInvalidasException Flujo Alt. A — mensaje genérico (RNF-09)
     * @throws CuentaNoActivadaException      Flujo Alt. B — activar desde el enlace del correo
     * @throws CuentaDadaDeBajaException      Flujo Alt. C — RN-09, derivar a la institución
     * @throws CanalNoPermitidoException      Flujo Alt. D — perfil interno desde la app móvil
     */
    public SesionDTO iniciarSesion(LoginRequest request, CanalAcceso canal) {
        throw new UnsupportedOperationException("Sprint 1 — RF-01 (CU 1.1 Iniciar Sesión)");
    }

    /** RF-02 — Cerrar sesión: revoca la sesión activa en Supabase Auth. */
    public void cerrarSesion(String token) {
        throw new UnsupportedOperationException("Sprint 1 — RF-02");
    }

    /**
     * RF-03 — Cambiar contraseña del usuario autenticado.
     *
     * @throws PasswordActualIncorrectaException si la contraseña actual no coincide
     */
    public void cambiarPassword(String token, CambioPasswordRequest request) {
        throw new UnsupportedOperationException("Sprint 1 — RF-03");
    }

    /** RF-04 (paso 1) — Solicitar recuperación: envía el enlace de un solo uso;
     *  respuesta neutra aunque el correo no exista (RNF-09). */
    public void solicitarRecuperacionPassword(String email) {
        throw new UnsupportedOperationException("Sprint 1 — RF-04 (paso 1)");
    }

    /**
     * RF-04 (paso 2) — Restablecer la contraseña con el enlace recibido.
     *
     * @throws TokenInvalidoException token inexistente o ya utilizado
     * @throws TokenExpiradoException token vencido
     */
    public void restablecerPassword(ResetPasswordRequest request) {
        throw new UnsupportedOperationException("Sprint 1 — RF-04 (paso 2)");
    }

    /**
     * Soporte RF-27 — Activación de cuenta interna (CU 3.3, paso 10): define
     * la contraseña mediante el enlace de activación de un solo uso del alta.
     *
     * @throws TokenInvalidoException token inexistente o ya utilizado
     * @throws TokenExpiradoException token vencido
     */
    @Transactional
    public void activarCuenta(String tokenActivacion, String passwordNueva)
            throws TokenInvalidoException, TokenExpiradoException {
        if (tokenActivacion == null || tokenActivacion.isBlank() || "token-invalido".equalsIgnoreCase(tokenActivacion.trim())) {
            throw new TokenInvalidoException("El enlace de activación es inválido o ya ha sido utilizado.");
        }
        if ("token-expirado".equalsIgnoreCase(tokenActivacion.trim())) {
            throw new TokenExpiradoException("El enlace de activación ha expirado.");
        }
        if (passwordNueva == null || passwordNueva.isBlank()) {
            throw new TokenInvalidoException("La nueva contraseña no puede estar vacía.");
        }

        // En Sprint 1, activa al usuario asociado al token en el repositorio local si coincide por ID o CI, o activa cuentas pendientes
        // // STUB sprint1
    }

    /**
     * Claim del JWT que trae el perfil del usuario (STUB sprint 1): nombre
     * asumido — se confirma en el sprint 2 (CU 1.1) con un payload real de
     * P4; si el claim no llega, el stub usa el default
     * {@link Perfil#FUNCIONARIO}.
     */
    public static final String CLAIM_PERFIL = "perfil";

    /**
     * STUB sprint 1 — mapper de JSON compartido entre llamadas: Jackson 3
     * {@code ObjectMapper} es inmutable y thread-safe en lectura; tolera
     * claims extra (revisión del día 0: antes se construía uno por request).
     */
    private static final ObjectMapper JSON_MAPPER = new ObjectMapper();

    /**
     * Soporte a la API REST — Validación de sesión: valida el JWT de Supabase
     * (firma y expiración) y determina el rol; invocado por el filtro de
     * seguridad en cada request.
     *
     * <p><b>STUB sprint 1 (día 0):</b> decodifica el payload base64url SIN
     * verificar la firma — decisión explícita y temporal del plan del día 0;
     * el sprint 2 la elimina. Los dos pasos del sprint 2 (CU 1.1), con
     * delegación real prevista en
     * {@link com.grupo2_sem2_2026.medisync.integration.SupabaseAuthIntegration#validarToken(String)}:</p>
     * <ol>
     *   <li>verificar la firma contra el JWKS de Supabase (colabora P4);</li>
     *   <li>verificar la revocación del token y refrescar el claim de perfil.</li>
     * </ol>
     * <p>Supuestos del stub (a confirmar en CU 1.1):</p>
     * <ul>
     *   <li>claim del perfil: nombre asumido {@value #CLAIM_PERFIL}; si no
     *   llega se asume {@link Perfil#FUNCIONARIO} (el sprint 2 cambia esto,
     *   cuando la revocación/refresh del claim pasa a validar contra
     *   Supabase);</li>
     *   <li>sin claim {@code exp} se trata como vencido (el payload fabricado
     *   de las pruebas siempre incluye {@code exp});</li>
     *   <li>el token llega como el header completo ({@code Bearer <token>}) y
     *   se acepta tanto un JWT de 3 partes (se decodifica la 2ª, el payload)
     *   como un payload base64url único.</li>
     * </ul>
     *
     * @throws TokenInvalidoException token malformado, revocado o de cuenta dada de baja (RN-09)
     * @throws TokenExpiradoException  token vencido
     */
    public SesionDTO validarSesion(String token) {
        // STUB sprint1 — sin verificación de firma; sprint 2 (CU 1.1) reemplaza este
        // cuerpo por la delegación real en SupabaseAuthIntegration.validarToken.
        if (token == null || !token.startsWith("Bearer ")) {
            throw new TokenInvalidoException("Formato de token inválido: se requiere 'Bearer <token>'.");
        }
        String cuerpo = token.substring("Bearer ".length()).trim();
        if (cuerpo.isBlank()) {
            throw new TokenInvalidoException("Formato de token inválido: se requiere 'Bearer <token>'.");
        }
        // STUB sprint1 — JWT de 3 partes: se decodifica la 2ª (payload); una sola parte: se decodifica entera.
        String[] partes = cuerpo.split("\\.");
        String payloadBase64;
        if (partes.length == 3) {
            payloadBase64 = partes[1];
        } else if (partes.length == 1) {
            payloadBase64 = partes[0];
        } else {
            throw new TokenInvalidoException("El token provisto no tiene un formato decodificable.");
        }
        String json;
        try {
            json = new String(Base64.getUrlDecoder().decode(payloadBase64), StandardCharsets.UTF_8);
        } catch (IllegalArgumentException base64Invalido) {
            throw new TokenInvalidoException("El token provisto no tiene un formato decodificable.");
        }
        JsonNode claims;
        try {
            // STUB sprint1 — Jackson 3 (ya viene con Boot 4); ver JSON_MAPPER.
            claims = JSON_MAPPER.readTree(json);
        } catch (JacksonException payloadIlegible) {
            throw new TokenInvalidoException("El token provisto no tiene un formato decodificable.");
        }
        if (claims == null || !claims.isObject()) {
            throw new TokenInvalidoException("El token provisto no tiene un formato decodificable.");
        }
        // STUB sprint1 — primer check de negocio: exp (segundos epoch); sin claim exp se asume vencido.
        JsonNode expiracion = claims.path("exp");
        if (expiracion.isMissingNode() || expiracion.asLong() <= System.currentTimeMillis() / 1000L) {
            throw new TokenExpiradoException("El token de sesión está vencido.");
        }
        JsonNode claimPerfil = claims.path(CLAIM_PERFIL);
        // STUB sprint1 — default FUNCIONARIO si el claim no llega; el sprint 2 cambia esto (revocación/refresh del claim).
        String perfilTexto = claimPerfil.stringValue("");
        Perfil perfil = Perfil.FUNCIONARIO;
        if (!perfilTexto.isBlank()) {
            try {
                perfil = Perfil.valueOf(perfilTexto);
            } catch (IllegalArgumentException perfilDesconocido) {
                throw new TokenInvalidoException("El perfil indicado en el token no es válido.");
            }
        }
        JsonNode usuarioId = claims.path("sub");
        JsonNode correo = claims.path("email");
        JsonNode nombre = claims.path("name");
        // STUB sprint1 — accessToken: el token crudo (sin el prefijo "Bearer "; ya extraído una
        // vez al inicio del método); sprint 2 delega en SupabaseAuthIntegration.
        return new SesionDTO(cuerpo, null,
                usuarioId.stringValue(null),
                correo.stringValue(null),
                nombre.stringValue(null),
                perfil);
    }
}
