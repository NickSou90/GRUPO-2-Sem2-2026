package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.config.ActorSistema;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.CodigoDosPasosInvalidoException;
import com.grupo2_sem2_2026.medisync.exception.CredencialesInvalidasException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.DemasiadosMensajesException;
import com.grupo2_sem2_2026.medisync.exception.FallaServicioAuthException;
import com.grupo2_sem2_2026.medisync.exception.PasswordActualIncorrectaException;
import com.grupo2_sem2_2026.medisync.exception.TokenInvalidoException;
import com.grupo2_sem2_2026.medisync.integration.SupabaseAuthIntegration;
import com.grupo2_sem2_2026.medisync.model.CodigoDosPasos;
import com.grupo2_sem2_2026.medisync.model.PropositoCodigo;
import com.grupo2_sem2_2026.medisync.model.SesionDosPasos;
import com.grupo2_sem2_2026.medisync.model.Usuario;
import com.grupo2_sem2_2026.medisync.repository.CodigoDosPasosRepository;
import com.grupo2_sem2_2026.medisync.repository.SesionDosPasosRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.Clock;
import java.time.Duration;
import java.time.OffsetDateTime;
import java.util.HexFormat;
import java.util.UUID;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Verificación en dos pasos por correo (2FA opcional, V13).
 *
 * <p><b>Activar</b> (desde el perfil): el usuario confirma su contraseña, recibe un
 * código de 6 dígitos por correo y lo ingresa. Recién ahí queda activa: así se
 * comprueba que el correo le llega antes de exigirlo en el login. <b>Desactivar</b>
 * pide solo la contraseña.</p>
 *
 * <p><b>Login</b> (AuthService.iniciarSesion): con la verificación activa, el primer
 * llamado manda el código; el segundo, con el código correcto, devuelve la sesión y
 * la registra como verificada en {@code sesion_dos_pasos}. Un token cuya sesión no
 * esté registrada no autentica ({@link #sesionVerificada(UUID)}): así no se saltea el
 * código iniciando sesión directo contra Supabase.</p>
 *
 * <p>Códigos: vencen a los {@value #MINUTOS_VIGENCIA} minutos, admiten
 * {@value #MAX_INTENTOS} intentos y solo vale el último enviado para cada propósito.
 * Se mandan hasta {@value #MAX_ENVIOS_POR_HORA} por hora por usuario (cuota de
 * Resend). Se guarda solo el hash SHA-256.</p>
 */
@Service
public class DosPasosService {

    static final int MINUTOS_VIGENCIA = 10;
    static final int MAX_INTENTOS = 5;
    static final int MAX_ENVIOS_POR_HORA = 5;

    private static final Logger log = LoggerFactory.getLogger(DosPasosService.class);
    private static final SecureRandom ALEATORIO = new SecureRandom();

    private final CodigoDosPasosRepository codigoRepository;
    private final SesionDosPasosRepository sesionRepository;
    private final UsuarioRepository usuarioRepository;
    private final SupabaseAuthIntegration supabaseAuthIntegration;
    private final NotificacionService notificacionService;

    private Clock reloj = Clock.systemUTC();

    public DosPasosService(CodigoDosPasosRepository codigoRepository, SesionDosPasosRepository sesionRepository,
                           UsuarioRepository usuarioRepository, SupabaseAuthIntegration supabaseAuthIntegration,
                           NotificacionService notificacionService) {
        this.codigoRepository = codigoRepository;
        this.sesionRepository = sesionRepository;
        this.usuarioRepository = usuarioRepository;
        this.supabaseAuthIntegration = supabaseAuthIntegration;
        this.notificacionService = notificacionService;
    }

    /** Solo para tests: fija la hora actual. */
    void setReloj(Clock reloj) {
        this.reloj = reloj;
    }

    // ---------------------------------------------------------------- perfil

    /** Si el usuario autenticado tiene la verificación activa. */
    @Transactional(readOnly = true)
    public boolean estaActiva(SesionDTO sesion) {
        return usuarioDe(sesion).isDosPasosActivo();
    }

    /**
     * Paso 1 de la activación: confirma la contraseña y manda el código al correo.
     *
     * @throws PasswordActualIncorrectaException la contraseña no coincide
     * @throws DatosInvalidosException           falta la contraseña o la verificación ya está activa
     * @throws DemasiadosMensajesException       se superó el límite de códigos por hora
     */
    @Transactional
    public String solicitarActivacion(SesionDTO sesion, String password) {
        Usuario usuario = usuarioDe(sesion);
        if (usuario.isDosPasosActivo()) {
            throw new DatosInvalidosException("La verificación en dos pasos ya está activa.");
        }
        confirmarPassword(usuario, password);
        enviarCodigo(usuario, PropositoCodigo.ACTIVACION);
        return enmascararCorreo(usuario.getCorreo());
    }

    /**
     * Paso 2 de la activación: con el código correcto la verificación queda activa. La
     * sesión actual se registra como verificada para que siga funcionando; las otras
     * sesiones abiertas del usuario dejan de autenticar.
     *
     * @throws CodigoDosPasosInvalidoException código faltante, incorrecto o vencido
     */
    @Transactional(noRollbackFor = CodigoDosPasosInvalidoException.class)
    public void activar(SesionDTO sesion, String codigo) {
        Usuario usuario = usuarioDe(sesion);
        if (usuario.isDosPasosActivo()) {
            throw new DatosInvalidosException("La verificación en dos pasos ya está activa.");
        }
        verificarCodigo(usuario, PropositoCodigo.ACTIVACION, codigo);
        usuario.setDosPasosActivo(true);
        usuarioRepository.save(usuario);
        registrarSesion(usuario, supabaseAuthIntegration.idDeSesion(sesion.accessToken()));
    }

    /**
     * Desactiva la verificación confirmando la contraseña.
     *
     * @throws PasswordActualIncorrectaException la contraseña no coincide
     * @throws DatosInvalidosException           falta la contraseña o la verificación no está activa
     */
    @Transactional
    public void desactivar(SesionDTO sesion, String password) {
        Usuario usuario = usuarioDe(sesion);
        if (!usuario.isDosPasosActivo()) {
            throw new DatosInvalidosException("La verificación en dos pasos no está activa.");
        }
        confirmarPassword(usuario, password);
        usuario.setDosPasosActivo(false);
        usuarioRepository.save(usuario);
        sesionRepository.borrarDelUsuario(usuario.getId());
    }

    // ---------------------------------------------------------------- login

    /**
     * Primer paso del login: manda el código. La solicitud llega sin sesión, así que
     * escribe como proceso del sistema.
     *
     * @return el correo de destino parcialmente oculto
     * @throws DemasiadosMensajesException se superó el límite de códigos por hora
     */
    @ActorSistema("LOGIN_DOS_PASOS")
    @Transactional
    public String enviarCodigoLogin(Usuario usuario) {
        enviarCodigo(usuario, PropositoCodigo.LOGIN);
        return enmascararCorreo(usuario.getCorreo());
    }

    /**
     * Segundo paso del login: valida el código y registra la sesión nueva como verificada.
     * Un intento fallido queda guardado aunque se lance la excepción.
     *
     * @throws CodigoDosPasosInvalidoException código faltante, incorrecto o vencido
     */
    @ActorSistema("LOGIN_DOS_PASOS")
    @Transactional(noRollbackFor = CodigoDosPasosInvalidoException.class)
    public void verificarCodigoLogin(Usuario usuario, String codigo, UUID sesionId) {
        verificarCodigo(usuario, PropositoCodigo.LOGIN, codigo);
        registrarSesion(usuario, sesionId);
    }

    /** Si la sesión de Supabase completó el segundo paso (solo importa con la verificación activa). */
    @Transactional(readOnly = true)
    public boolean sesionVerificada(UUID sesionId) {
        return sesionId != null && sesionRepository.existsById(sesionId);
    }

    /** Al cerrar sesión la fila de la sesión ya no sirve. */
    @Transactional
    public void olvidarSesion(UUID sesionId) {
        if (sesionId != null && sesionRepository.existsById(sesionId)) {
            sesionRepository.deleteById(sesionId);
        }
    }

    // ---------------------------------------------------------------- internos

    private void enviarCodigo(Usuario usuario, PropositoCodigo proposito) {
        OffsetDateTime ahora = OffsetDateTime.now(reloj);
        if (codigoRepository.countByUsuarioIdAndCreadoEnAfter(usuario.getId(), ahora.minusHours(1))
                >= MAX_ENVIOS_POR_HORA) {
            throw new DemasiadosMensajesException(
                    "Se enviaron demasiados códigos en la última hora. Espera un rato e inténtalo de nuevo.");
        }
        codigoRepository.borrarAnteriores(usuario.getId(), ahora.minusDays(1));

        String codigo = "%06d".formatted(ALEATORIO.nextInt(1_000_000));
        CodigoDosPasos registro = new CodigoDosPasos();
        registro.setUsuarioId(usuario.getId());
        registro.setProposito(proposito);
        registro.setCodigoHash(hash(usuario.getId(), codigo));
        registro.setVenceEn(ahora.plus(Duration.ofMinutes(MINUTOS_VIGENCIA)));
        registro.setCreadoEn(ahora);
        codigoRepository.save(registro);

        notificacionService.enviarCodigoDosPasos(usuario.getCorreo(), codigo, MINUTOS_VIGENCIA,
                proposito == PropositoCodigo.ACTIVACION);
    }

    private void verificarCodigo(Usuario usuario, PropositoCodigo proposito, String codigo) {
        String ingresado = codigo == null ? "" : codigo.trim();
        if (!ingresado.matches("\\d{6}")) {
            throw new CodigoDosPasosInvalidoException("Ingresa el código de 6 dígitos que te enviamos por correo.");
        }
        OffsetDateTime ahora = OffsetDateTime.now(reloj);
        CodigoDosPasos vigente = codigoRepository
                .findFirstByUsuarioIdAndPropositoOrderByIdDesc(usuario.getId(), proposito)
                .filter(c -> !c.isUsado() && c.getVenceEn().isAfter(ahora) && c.getIntentos() < MAX_INTENTOS)
                .orElseThrow(() -> new CodigoDosPasosInvalidoException(
                        "El código venció o ya no es válido. Pide uno nuevo."));

        boolean coincide = MessageDigest.isEqual(
                hash(usuario.getId(), ingresado).getBytes(StandardCharsets.US_ASCII),
                vigente.getCodigoHash().getBytes(StandardCharsets.US_ASCII));
        if (!coincide) {
            vigente.setIntentos(vigente.getIntentos() + 1);
            codigoRepository.save(vigente);
            int restantes = MAX_INTENTOS - vigente.getIntentos();
            throw new CodigoDosPasosInvalidoException(restantes > 0
                    ? "El código es incorrecto. Te quedan " + restantes + (restantes == 1 ? " intento." : " intentos.")
                    : "El código es incorrecto y se agotaron los intentos. Pide uno nuevo.");
        }
        vigente.setUsado(true);
        codigoRepository.save(vigente);
    }

    private void registrarSesion(Usuario usuario, UUID sesionId) {
        if (sesionId == null) {
            throw new FallaServicioAuthException("Supabase Auth devolvió una sesión sin identificador.");
        }
        sesionRepository.borrarSesionesCerradas(usuario.getId());
        sesionRepository.save(new SesionDosPasos(sesionId, usuario.getId(), OffsetDateTime.now(reloj)));
    }

    /**
     * Supabase no ofrece "verificar contraseña": se comprueba iniciando una sesión, que
     * se cierra enseguida (igual que RF-03).
     */
    private void confirmarPassword(Usuario usuario, String password) {
        if (password == null || password.isBlank()) {
            throw new DatosInvalidosException("Ingresa tu contraseña.");
        }
        SesionDTO verificacion;
        try {
            verificacion = supabaseAuthIntegration.iniciarSesion(usuario.getCorreo(), password);
        } catch (CredencialesInvalidasException incorrecta) {
            throw new PasswordActualIncorrectaException("La contraseña es incorrecta.");
        }
        try {
            supabaseAuthIntegration.cerrarSesion(verificacion.accessToken());
        } catch (FallaServicioAuthException falla) {
            log.warn("No se cerró la sesión usada para confirmar la contraseña del usuario {}: {}",
                    usuario.getId(), falla.getMessage());
        }
    }

    private Usuario usuarioDe(SesionDTO sesion) {
        try {
            return usuarioRepository.findById(Long.valueOf(sesion.usuarioId()))
                    .orElseThrow(() -> new TokenInvalidoException("La sesión no corresponde a una cuenta activa."));
        } catch (NumberFormatException idInvalido) {
            throw new TokenInvalidoException("La sesión no corresponde a una cuenta activa.");
        }
    }

    static String hash(Long usuarioId, String codigo) {
        try {
            MessageDigest sha = MessageDigest.getInstance("SHA-256");
            return HexFormat.of().formatHex(sha.digest((usuarioId + ":" + codigo).getBytes(StandardCharsets.UTF_8)));
        } catch (NoSuchAlgorithmException sinSha256) {
            throw new IllegalStateException("La JVM no ofrece SHA-256.", sinSha256);
        }
    }

    /** {@code juan.perez@gmail.com} → {@code j***@gmail.com}. */
    static String enmascararCorreo(String correo) {
        int arroba = correo == null ? -1 : correo.indexOf('@');
        if (arroba < 1) {
            return "tu correo";
        }
        return correo.charAt(0) + "***" + correo.substring(arroba);
    }
}
