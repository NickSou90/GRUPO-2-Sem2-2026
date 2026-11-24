package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.ActivarCuentaRequest;
import com.grupo2_sem2_2026.medisync.dto.CambioPasswordRequest;
import com.grupo2_sem2_2026.medisync.dto.CodigoDosPasosRequest;
import com.grupo2_sem2_2026.medisync.dto.EstadoDosPasosDTO;
import com.grupo2_sem2_2026.medisync.dto.LoginRequest;
import com.grupo2_sem2_2026.medisync.dto.PasswordRequest;
import com.grupo2_sem2_2026.medisync.dto.RecuperarPasswordRequest;
import com.grupo2_sem2_2026.medisync.dto.ResetPasswordRequest;
import com.grupo2_sem2_2026.medisync.dto.SegundoPasoRequeridoDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.SegundoPasoRequeridoException;
import com.grupo2_sem2_2026.medisync.exception.TokenExpiradoException;
import com.grupo2_sem2_2026.medisync.exception.TokenInvalidoException;
import com.grupo2_sem2_2026.medisync.model.CanalAcceso;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import com.grupo2_sem2_2026.medisync.service.DosPasosService;
import com.grupo2_sem2_2026.medisync.service.UsoCanalService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * API REST de autenticación y activación de cuenta (CU 3.3).
 */
@RestController
@RequestMapping("/api/auth")
public class AutentificacionController {

    private static final Logger log = LoggerFactory.getLogger(AutentificacionController.class);

    private final AuthService authService;
    private final DosPasosService dosPasosService;
    private final UsoCanalService usoCanalService;

    public AutentificacionController(AuthService authService, DosPasosService dosPasosService,
                                     UsoCanalService usoCanalService) {
        this.authService = authService;
        this.dosPasosService = dosPasosService;
        this.usoCanalService = usoCanalService;
    }

    /**
     * POST /api/auth/login — CU 1.1 Iniciar Sesión (público).
     *
     * <p>El header opcional {@code X-Canal} ({@code WEB} o {@code MOVIL},
     * {@code WEB} por defecto) indica desde qué cliente se inicia sesión, para
     * el Flujo Alternativo D (perfiles internos desde la app móvil).</p>
     *
     * <p>Verificación en dos pasos: si la cuenta la tiene activa y el cuerpo no trae
     * {@code codigo}, responde 202 {@code {requiereCodigo: true, correo}} y manda el
     * código por correo; el cliente repite el login con el código.</p>
     *
     * <p>Si quien entra es un paciente, se registra el canal para la estadística de uso
     * de canales del administrador; si ese registro falla, el login no se ve afectado.</p>
     */
    @PostMapping("/login")
    public ResponseEntity<SesionDTO> iniciarSesion(
            @RequestBody LoginRequest request,
            @RequestHeader(value = "X-Canal", required = false) String canal
    ) {
        CanalAcceso canalAcceso = canalDeAcceso(canal);
        SesionDTO sesion = authService.iniciarSesion(request, canalAcceso);
        registrarCanal(sesion, canalAcceso);
        return ResponseEntity.ok(sesion);
    }

    private void registrarCanal(SesionDTO sesion, CanalAcceso canal) {
        if (sesion == null || sesion.perfil() != Perfil.PACIENTE) {
            return;
        }
        try {
            usoCanalService.registrarAcceso(Long.valueOf(sesion.usuarioId()), canal);
        } catch (RuntimeException falla) {
            log.warn("No se registró el canal {} del paciente {}: {}", canal, sesion.usuarioId(), falla.getMessage());
        }
    }

    /**
     * POST /api/auth/activar-cuenta — CU 3.3 (Cierre, público): el usuario
     * interno define su contraseña con el código del enlace de activación.
     * Las validaciones y sus mensajes son de AuthService.activarCuenta.
     */
    @PostMapping("/activar-cuenta")
    public ResponseEntity<Void> activarCuenta(@RequestBody ActivarCuentaRequest request) {
        authService.activarCuenta(
                request == null ? null : request.tokenActivacion(),
                request == null ? null : request.passwordNueva());
        return ResponseEntity.noContent().build();
    }

    /**
     * POST /api/auth/logout — RF-02 Cerrar sesión: revoca la sesión en
     * Supabase; el token deja de autenticar desde ese momento.
     */
    @PostMapping("/logout")
    public ResponseEntity<Void> cerrarSesion(@AuthenticationPrincipal SesionDTO sesion) {
        authService.cerrarSesion(sesion.accessToken());
        return ResponseEntity.noContent().build();
    }

    /**
     * POST /api/auth/cambiar-password — RF-03: el usuario autenticado cambia
     * su contraseña indicando la actual. Cierra sus otras sesiones.
     */
    @PostMapping("/cambiar-password")
    public ResponseEntity<Void> cambiarPassword(
            @AuthenticationPrincipal SesionDTO sesion,
            @RequestBody CambioPasswordRequest request
    ) {
        authService.cambiarPassword(sesion, request);
        return ResponseEntity.noContent().build();
    }

    /**
     * POST /api/auth/recuperar-password — RF-04 (paso 1, público): envía el
     * enlace de recuperación. Responde 204 exista o no la cuenta (RNF-09).
     */
    @PostMapping("/recuperar-password")
    public ResponseEntity<Void> solicitarRecuperacionPassword(@RequestBody RecuperarPasswordRequest request) {
        authService.solicitarRecuperacionPassword(request == null ? null : request.email());
        return ResponseEntity.noContent().build();
    }

    /**
     * POST /api/auth/restablecer-password — RF-04 (paso 2, público): define la
     * nueva contraseña con el código del enlace. Cierra todas las sesiones.
     */
    @PostMapping("/restablecer-password")
    public ResponseEntity<Void> restablecerPassword(@RequestBody ResetPasswordRequest request) {
        authService.restablecerPassword(request);
        return ResponseEntity.noContent().build();
    }

    /**
     * GET /api/auth/session — Soporte bootstrap: datos de la sesión que ya
     * autenticó la cadena de seguridad (perfil, nombre, id).
     */
    @GetMapping("/session")
    public ResponseEntity<SesionDTO> obtenerSesion(@AuthenticationPrincipal SesionDTO sesion) {
        return ResponseEntity.ok(sesion);
    }

    /** GET /api/auth/dos-pasos — si el usuario autenticado tiene la verificación en dos pasos activa. */
    @GetMapping("/dos-pasos")
    public ResponseEntity<EstadoDosPasosDTO> estadoDosPasos(@AuthenticationPrincipal SesionDTO sesion) {
        return ResponseEntity.ok(new EstadoDosPasosDTO(dosPasosService.estaActiva(sesion)));
    }

    /**
     * POST /api/auth/dos-pasos/solicitar-activacion — paso 1 de la activación: con la
     * contraseña correcta manda un código al correo. Responde 202 con el correo de destino
     * parcialmente oculto.
     */
    @PostMapping("/dos-pasos/solicitar-activacion")
    public ResponseEntity<SegundoPasoRequeridoDTO> solicitarActivacionDosPasos(
            @AuthenticationPrincipal SesionDTO sesion,
            @RequestBody(required = false) PasswordRequest request
    ) {
        String correo = dosPasosService.solicitarActivacion(sesion, request == null ? null : request.password());
        return ResponseEntity.status(HttpStatus.ACCEPTED).body(new SegundoPasoRequeridoDTO(true, correo));
    }

    /** POST /api/auth/dos-pasos/activar — paso 2 de la activación: con el código correcto queda activa. */
    @PostMapping("/dos-pasos/activar")
    public ResponseEntity<Void> activarDosPasos(
            @AuthenticationPrincipal SesionDTO sesion,
            @RequestBody(required = false) CodigoDosPasosRequest request
    ) {
        dosPasosService.activar(sesion, request == null ? null : request.codigo());
        return ResponseEntity.noContent().build();
    }

    /** POST /api/auth/dos-pasos/desactivar — desactiva la verificación confirmando la contraseña. */
    @PostMapping("/dos-pasos/desactivar")
    public ResponseEntity<Void> desactivarDosPasos(
            @AuthenticationPrincipal SesionDTO sesion,
            @RequestBody(required = false) PasswordRequest request
    ) {
        dosPasosService.desactivar(sesion, request == null ? null : request.password());
        return ResponseEntity.noContent().build();
    }

    private CanalAcceso canalDeAcceso(String canal) {
        if (canal == null || canal.isBlank()) {
            return CanalAcceso.WEB;
        }
        try {
            return CanalAcceso.valueOf(canal.trim().toUpperCase());
        } catch (IllegalArgumentException canalDesconocido) {
            throw new DatosInvalidosException("El canal debe ser WEB o MOVIL.");
        }
    }

    /** El login con verificación en dos pasos espera el código: no es un error. */
    @ExceptionHandler(SegundoPasoRequeridoException.class)
    public ResponseEntity<SegundoPasoRequeridoDTO> handleSegundoPasoRequerido(SegundoPasoRequeridoException ex) {
        return ResponseEntity.status(HttpStatus.ACCEPTED)
                .body(new SegundoPasoRequeridoDTO(true, ex.getCorreoEnmascarado()));
    }

    @ExceptionHandler(TokenInvalidoException.class)
    public ResponseEntity<ProblemDetail> handleTokenInvalido(TokenInvalidoException ex) {
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(HttpStatus.BAD_REQUEST, ex.getMessage());
        problem.setTitle("Token inválido");
        return ResponseEntity.badRequest().body(problem);
    }

    @ExceptionHandler(TokenExpiradoException.class)
    public ResponseEntity<ProblemDetail> handleTokenExpirado(TokenExpiradoException ex) {
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(HttpStatus.BAD_REQUEST, ex.getMessage());
        problem.setTitle("Token expirado");
        return ResponseEntity.badRequest().body(problem);
    }
}
