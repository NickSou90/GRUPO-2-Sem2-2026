package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.config.ActorSistema;
import com.grupo2_sem2_2026.medisync.dto.CambioPasswordRequest;
import com.grupo2_sem2_2026.medisync.dto.LoginRequest;
import com.grupo2_sem2_2026.medisync.dto.ResetPasswordRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.CanalNoPermitidoException;
import com.grupo2_sem2_2026.medisync.exception.CredencialesInvalidasException;
import com.grupo2_sem2_2026.medisync.exception.CuentaDadaDeBajaException;
import com.grupo2_sem2_2026.medisync.exception.CuentaNoActivadaException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.FallaServicioAuthException;
import com.grupo2_sem2_2026.medisync.exception.PasswordActualIncorrectaException;
import com.grupo2_sem2_2026.medisync.exception.SegundoPasoRequeridoException;
import com.grupo2_sem2_2026.medisync.exception.TokenInvalidoException;
import com.grupo2_sem2_2026.medisync.integration.SupabaseAuthIntegration;
import com.grupo2_sem2_2026.medisync.model.CanalAcceso;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.Usuario;
import com.grupo2_sem2_2026.medisync.repository.SesionAuthRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import java.util.Optional;
import java.util.UUID;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Autenticación y credenciales (RF-01 a RF-04, activación de RF-27): el backend
 * no emite tokens propios — delega en Supabase Auth y valida sus tokens para
 * determinar el rol de cada operación.
 *
 * <p>El perfil y el estado de la cuenta salen siempre de la tabla
 * {@code usuario}, buscada por {@code auth_id} (el {@code sub} del JWT): el
 * token de Supabase no trae el perfil de MediSync (deuda D-008).</p>
 */
@Service
public class AuthService {

    /** Claim de Supabase con el id de la sesión (fila de {@code auth.sessions}). */
    private static final String CLAIM_SESION = "session_id";

    /** Mismo mínimo que Supabase Auth (Authentication -> Providers -> Email); sin caracteres obligatorios. */
    private static final int LARGO_MINIMO_PASSWORD = 6;

    private static final Logger log = LoggerFactory.getLogger(AuthService.class);

    private final UsuarioRepository usuarioRepository;
    private final SesionAuthRepository sesionAuthRepository;
    private final SupabaseAuthIntegration supabaseAuthIntegration;
    private final NotificacionService notificacionService;
    private final EnlacesFront enlacesFront;
    private final DosPasosService dosPasosService;

    public AuthService(UsuarioRepository usuarioRepository, SesionAuthRepository sesionAuthRepository,
                       SupabaseAuthIntegration supabaseAuthIntegration, NotificacionService notificacionService,
                       EnlacesFront enlacesFront, DosPasosService dosPasosService) {
        this.usuarioRepository = usuarioRepository;
        this.sesionAuthRepository = sesionAuthRepository;
        this.supabaseAuthIntegration = supabaseAuthIntegration;
        this.notificacionService = notificacionService;
        this.enlacesFront = enlacesFront;
        this.dosPasosService = dosPasosService;
    }

    /**
     * RF-01 — CU 1.1 Iniciar Sesión: valida credenciales contra Supabase,
     * identifica el perfil y verifica el estado de la cuenta. Si la cuenta tiene
     * verificación en dos pasos, exige además el código enviado por correo.
     *
     * <p>Sin transacción propia: las escrituras de la verificación en dos pasos las hace
     * DosPasosService en las suyas (una transacción de solo lectura acá las impediría).</p>
     *
     * @throws CredencialesInvalidasException Flujo Alt. A — mensaje genérico (RNF-09)
     * @throws CuentaNoActivadaException      Flujo Alt. B — activar desde el enlace del correo
     * @throws CuentaDadaDeBajaException      Flujo Alt. C — RN-09, derivar a la institución
     * @throws CanalNoPermitidoException      Flujo Alt. D — perfil interno desde la app móvil
     * @throws SegundoPasoRequeridoException  la cuenta tiene verificación en dos pasos y no llegó
     *                                        código: se acaba de enviar uno por correo
     * @throws com.grupo2_sem2_2026.medisync.exception.CodigoDosPasosInvalidoException
     *                                        el código llegó pero es incorrecto o venció
     */
    public SesionDTO iniciarSesion(LoginRequest request, CanalAcceso canal) {
        if (request == null || request.email() == null || request.email().isBlank()
                || request.password() == null || request.password().isBlank()) {
            throw new DatosInvalidosException("El correo y la contraseña son obligatorios.");
        }

        // Pasos 4 y 5: Supabase valida las credenciales (Flujos Alt. A y B)
        SesionDTO sesionSupabase = supabaseAuthIntegration.iniciarSesion(request.email().trim(), request.password());

        // Paso 6: perfil y estado de la cuenta
        Usuario usuario = buscarPorCuentaAuth(sesionSupabase.usuarioId())
                .orElseThrow(() -> new CredencialesInvalidasException("El correo o la contraseña son incorrectos."));
        if (usuario instanceof Paciente paciente && !paciente.isRegistrado()) {
            throw new CuentaNoActivadaException(
                    "La cuenta todavía no fue activada. Actívela desde el enlace enviado a su correo."
            );
        }
        if (!usuario.isActivo()) {
            throw new CuentaDadaDeBajaException(
                    "La cuenta fue dada de baja. Comuníquese con la institución."
            );
        }
        if (canal == CanalAcceso.MOVIL && usuario.getTipo() != Perfil.PACIENTE) {
            throw new CanalNoPermitidoException(
                    "La aplicación móvil es exclusiva para pacientes. Ingrese desde la web."
            );
        }
        if (usuario.isDosPasosActivo()) {
            completarSegundoPaso(usuario, sesionSupabase.accessToken(), request.codigo());
        }

        return new SesionDTO(
                sesionSupabase.accessToken(),
                sesionSupabase.refreshToken(),
                String.valueOf(usuario.getId()),
                usuario.getCorreo(),
                nombreCompleto(usuario),
                usuario.getTipo()
        );
    }

    /**
     * Verificación en dos pasos del login. Sin código: la sesión recién abierta en
     * Supabase se cierra (no se entrega), se manda el código y se avisa al cliente que lo
     * pida. Con código: si es correcto la sesión queda registrada como verificada; si no,
     * también se cierra.
     */
    private void completarSegundoPaso(Usuario usuario, String accessToken, String codigo) {
        if (estaVacio(codigo)) {
            cerrarSinAvisar(accessToken, usuario);
            throw new SegundoPasoRequeridoException(dosPasosService.enviarCodigoLogin(usuario));
        }
        try {
            dosPasosService.verificarCodigoLogin(usuario, codigo, supabaseAuthIntegration.idDeSesion(accessToken));
        } catch (RuntimeException codigoRechazado) {
            cerrarSinAvisar(accessToken, usuario);
            throw codigoRechazado;
        }
    }

    private void cerrarSinAvisar(String accessToken, Usuario usuario) {
        try {
            supabaseAuthIntegration.cerrarSesion(accessToken);
        } catch (FallaServicioAuthException falla) {
            log.warn("No se cerró la sesión sin segundo paso del usuario {}: {}", usuario.getId(), falla.getMessage());
        }
    }

    /**
     * RF-02 — Cerrar sesión: revoca la sesión activa en Supabase Auth. Desde
     * ese momento el token deja de autenticar (ver {@link #sesionAutenticada(Jwt)}).
     *
     * @param token access token de la sesión autenticada (sin el prefijo {@code Bearer})
     */
    public void cerrarSesion(String token) {
        if (token == null || token.isBlank()) {
            throw new TokenInvalidoException("No hay una sesión para cerrar.");
        }
        supabaseAuthIntegration.cerrarSesion(token);
        try {
            dosPasosService.olvidarSesion(supabaseAuthIntegration.idDeSesion(token));
        } catch (RuntimeException falla) {
            log.warn("La sesión se cerró pero no se borró su verificación en dos pasos: {}", falla.getMessage());
        }
    }

    /**
     * RF-03 — Cambiar contraseña del usuario autenticado.
     *
     * <p>Supabase no ofrece "verificar contraseña": la actual se comprueba
     * iniciando una sesión con ella. El cambio se hace con el token del propio
     * usuario porque Supabase, al cambiar la contraseña, cierra todas las
     * sesiones salvo la del token usado: así el usuario sigue con su sesión y
     * se cierran la de verificación y las de otros dispositivos (verificado
     * contra Supabase).</p>
     *
     * @throws PasswordActualIncorrectaException si la contraseña actual no coincide
     * @throws DatosInvalidosException           contraseñas faltantes, nueva muy corta o igual a la actual
     */
    public void cambiarPassword(SesionDTO sesion, CambioPasswordRequest request) {
        if (request == null || estaVacio(request.passwordActual()) || estaVacio(request.passwordNueva())) {
            throw new DatosInvalidosException("La contraseña actual y la nueva son obligatorias.");
        }
        validarPasswordNueva(request.passwordNueva());
        if (request.passwordNueva().equals(request.passwordActual())) {
            throw new DatosInvalidosException("La nueva contraseña debe ser distinta de la actual.");
        }

        try {
            supabaseAuthIntegration.iniciarSesion(sesion.email(), request.passwordActual());
        } catch (CredencialesInvalidasException incorrecta) {
            throw new PasswordActualIncorrectaException("La contraseña actual es incorrecta.");
        }
        supabaseAuthIntegration.actualizarPassword(sesion.accessToken(), request.passwordNueva());
    }

    /**
     * RF-04 (paso 1) — Solicitar recuperación: envía el enlace de un solo uso;
     * respuesta neutra aunque el correo no exista (RNF-09).
     *
     * <p>Supabase genera el código y el backend arma el enlace a la pantalla
     * del front que lo canjea ({@code FRONT_URL/restablecer-password?token=...}).
     * El correo sale por NotificacionService (Resend).</p>
     *
     * @throws DatosInvalidosException el correo falta o no tiene formato válido
     */
    public void solicitarRecuperacionPassword(String email) {
        if (estaVacio(email) || !ValidacionCorreo.esValido(email.trim())) {
            throw new DatosInvalidosException("Ingrese un correo electrónico válido.");
        }
        String correo = email.trim();
        supabaseAuthIntegration.generarTokenRecuperacion(correo).ifPresent(token -> {
            notificacionService.enviarCorreoRecuperacion(correo, enlacesFront.recuperacion(token));
            // aviso en la interfaz (sin el enlace); si falla, el correo ya salió igual
            try {
                notificacionService.avisarRecuperacionEnviada(correo);
            } catch (RuntimeException falla) {
                log.warn("No se pudo guardar el aviso de recuperación en la interfaz: {}", falla.getMessage());
            }
        });
    }

    /**
     * RF-04 (paso 2) — Restablecer la contraseña con el enlace recibido.
     *
     * <p>La contraseña se valida antes de canjear el código, porque el canje
     * lo consume: si fallara después, el usuario tendría que pedir otro enlace.
     * Al final se cierran todas las sesiones de la cuenta: la contraseña
     * anterior pudo estar comprometida.</p>
     *
     * @throws TokenInvalidoException  enlace inexistente, ya utilizado o vencido (Supabase no los distingue)
     * @throws DatosInvalidosException contraseña nueva faltante o muy corta
     */
    public void restablecerPassword(ResetPasswordRequest request) {
        if (request == null || estaVacio(request.tokenRecuperacion())) {
            throw new TokenInvalidoException("El enlace de recuperación es inválido.");
        }
        if (estaVacio(request.passwordNueva())) {
            throw new DatosInvalidosException("La nueva contraseña es obligatoria.");
        }
        validarPasswordNueva(request.passwordNueva());

        String accessToken = supabaseAuthIntegration.verificarTokenRecuperacion(request.tokenRecuperacion().trim());
        supabaseAuthIntegration.actualizarPassword(accessToken, request.passwordNueva());
        try {
            supabaseAuthIntegration.cerrarTodasLasSesiones(accessToken);
        } catch (FallaServicioAuthException falla) {
            log.warn("La contraseña se restableció pero no se cerraron las sesiones de la cuenta: {}",
                    falla.getMessage());
        }
    }

    private static void validarPasswordNueva(String passwordNueva) {
        if (passwordNueva.length() < LARGO_MINIMO_PASSWORD) {
            throw new DatosInvalidosException(
                    "La nueva contraseña debe tener al menos " + LARGO_MINIMO_PASSWORD + " caracteres.");
        }
    }

    private static boolean estaVacio(String valor) {
        return valor == null || valor.isBlank();
    }

    /**
     * Soporte RF-27 — Activación de cuenta interna (CU 3.3, paso 10): define
     * la contraseña mediante el enlace de activación de un solo uso del alta.
     *
     * <p>Igual que en RF-04, la contraseña se valida antes de canjear el código
     * (el canje lo consume). Canjearlo devuelve una sesión de la cuenta: con
     * ella se define la contraseña y después se cierra, porque el usuario
     * todavía no inició sesión. La cuenta local pasa a {@code activo = true}.</p>
     *
     * @throws TokenInvalidoException  enlace inexistente, ya utilizado o vencido (Supabase no los distingue),
     *                                 o de una cuenta que no figura en el sistema
     * @throws DatosInvalidosException contraseña nueva faltante o muy corta
     */
    @ActorSistema("ACTIVACION_CUENTA")
    @Transactional
    public void activarCuenta(String tokenActivacion, String passwordNueva) {
        if (estaVacio(tokenActivacion)) {
            throw new TokenInvalidoException("El enlace de activación es inválido.");
        }
        if (estaVacio(passwordNueva)) {
            throw new DatosInvalidosException("La nueva contraseña es obligatoria.");
        }
        validarPasswordNueva(passwordNueva);

        SupabaseAuthIntegration.SesionDeCodigo sesion =
                supabaseAuthIntegration.verificarTokenActivacion(tokenActivacion.trim());
        Usuario usuario = usuarioRepository.buscarPorAuthId(sesion.authId())
                .orElseThrow(() -> new TokenInvalidoException("El enlace no corresponde a una cuenta del sistema."));
        supabaseAuthIntegration.actualizarPassword(sesion.accessToken(), passwordNueva);
        usuario.setActivo(true);
        usuarioRepository.save(usuario);
        try {
            supabaseAuthIntegration.cerrarSesion(sesion.accessToken());
        } catch (FallaServicioAuthException falla) {
            log.warn("La cuenta {} se activó pero no se cerró la sesión de activación: {}",
                    usuario.getId(), falla.getMessage());
        }
    }

    /**
     * Sesión del usuario a partir de un JWT de Supabase cuya firma, emisor,
     * audiencia y expiración ya fueron verificados. Es la regla única de
     * "sesión válida": la usa la cadena de Spring Security en cada request
     * (SesionJwtAuthenticationConverter).
     *
     * <p>Exige que la sesión de Supabase siga abierta (RF-02: tras cerrar
     * sesión el token deja de valer aunque no haya vencido) y que la cuenta
     * exista en {@code usuario}, esté activa (RN-09) y, si es paciente, haya
     * completado el registro. Si la cuenta tiene verificación en dos pasos, la sesión
     * además debe haberla completado (DosPasosService). El {@code usuarioId} devuelto es el id de la
     * tabla {@code usuario}, que es el que usan los services.</p>
     *
     * @throws TokenInvalidoException sesión cerrada o cuenta inexistente, inactiva o sin registro
     */
    @Transactional(readOnly = true)
    public SesionDTO sesionAutenticada(Jwt jwt) {
        UUID sessionId = comoUuid(jwt.getClaimAsString(CLAIM_SESION));
        if (sessionId == null || !sesionAuthRepository.existe(sessionId)) {
            throw new TokenInvalidoException("La sesión fue cerrada o ya no es válida.");
        }
        Usuario usuario = Optional.ofNullable(comoUuid(jwt.getSubject()))
                .flatMap(usuarioRepository::buscarPorAuthId)
                .filter(Usuario::isActivo)
                .filter(cuenta -> !(cuenta instanceof Paciente paciente) || paciente.isRegistrado())
                .orElseThrow(() -> new TokenInvalidoException("La sesión no corresponde a una cuenta activa."));
        if (usuario.isDosPasosActivo() && !dosPasosService.sesionVerificada(sessionId)) {
            throw new TokenInvalidoException("La sesión no completó la verificación en dos pasos.");
        }

        return new SesionDTO(
                jwt.getTokenValue(),
                null,
                String.valueOf(usuario.getId()),
                usuario.getCorreo(),
                nombreCompleto(usuario),
                usuario.getTipo()
        );
    }

    private Optional<Usuario> buscarPorCuentaAuth(String authId) {
        return Optional.ofNullable(comoUuid(authId)).flatMap(usuarioRepository::buscarPorAuthId);
    }

    private static UUID comoUuid(String valor) {
        if (valor == null) {
            return null;
        }
        try {
            return UUID.fromString(valor);
        } catch (IllegalArgumentException noEsUuid) {
            return null;
        }
    }

    private String nombreCompleto(Usuario usuario) {
        String nombre = usuario.getNombre() == null ? "" : usuario.getNombre();
        String apellido = usuario.getApellido() == null ? "" : usuario.getApellido();
        return (nombre + " " + apellido).trim();
    }
}
