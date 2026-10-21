package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.ActivarCuentaRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.TokenExpiradoException;
import com.grupo2_sem2_2026.medisync.exception.TokenInvalidoException;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.http.ResponseEntity;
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
     * GET /api/auth/session — Soporte bootstrap (stub sprint1)
     */
    @GetMapping("/session")
    public ResponseEntity<SesionDTO> obtenerSesion(
            @RequestHeader(value = "Authorization", required = false) String authorization
    ) {
        String token = "";
        if (authorization != null && authorization.regionMatches(true, 0, "Bearer ", 0, 7)) {
            token = authorization.substring(7).trim();
        } else if (authorization != null) {
            token = authorization.trim();
        }
        return ResponseEntity.ok(authService.validarSesion(token));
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
