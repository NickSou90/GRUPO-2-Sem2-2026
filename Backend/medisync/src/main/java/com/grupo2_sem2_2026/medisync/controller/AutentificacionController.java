package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.ActivarCuentaRequest;
import com.grupo2_sem2_2026.medisync.dto.LoginRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.TokenExpiradoException;
import com.grupo2_sem2_2026.medisync.exception.TokenInvalidoException;
import com.grupo2_sem2_2026.medisync.model.CanalAcceso;
import com.grupo2_sem2_2026.medisync.service.AuthService;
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

    private final AuthService authService;

    public AutentificacionController(AuthService authService) {
        this.authService = authService;
    }

    /**
     * POST /api/auth/login — CU 1.1 Iniciar Sesión (público).
     *
     * <p>El header opcional {@code X-Canal} ({@code WEB} o {@code MOVIL},
     * {@code WEB} por defecto) indica desde qué cliente se inicia sesión, para
     * el Flujo Alternativo D (perfiles internos desde la app móvil).</p>
     */
    @PostMapping("/login")
    public ResponseEntity<SesionDTO> iniciarSesion(
            @RequestBody LoginRequest request,
            @RequestHeader(value = "X-Canal", required = false) String canal
    ) {
        return ResponseEntity.ok(authService.iniciarSesion(request, canalDeAcceso(canal)));
    }

    /**
     * POST /api/auth/activar-cuenta — CU 3.3 (Cierre)
     */
    @PostMapping("/activar-cuenta")
    public ResponseEntity<Void> activarCuenta(@RequestBody ActivarCuentaRequest request) {
        if (request == null || request.tokenActivacion() == null || request.passwordNueva() == null) {
            ProblemDetail problem = ProblemDetail.forStatusAndDetail(
                    HttpStatus.BAD_REQUEST,
                    "El token de activación y la nueva contraseña son obligatorios."
            );
            problem.setTitle("Datos inválidos");
            return ResponseEntity.badRequest().build();
        }
        authService.activarCuenta(request.tokenActivacion(), request.passwordNueva());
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
     * GET /api/auth/session — Soporte bootstrap: datos de la sesión que ya
     * autenticó la cadena de seguridad (perfil, nombre, id).
     */
    @GetMapping("/session")
    public ResponseEntity<SesionDTO> obtenerSesion(@AuthenticationPrincipal SesionDTO sesion) {
        return ResponseEntity.ok(sesion);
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
