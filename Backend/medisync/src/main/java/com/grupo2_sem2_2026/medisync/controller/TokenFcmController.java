package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.dto.TokenFcmRequest;
import com.grupo2_sem2_2026.medisync.service.TokenFcmService;
import jakarta.validation.Valid;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;

/**
 * API REST de registro/baja del token FCM del dispositivo del paciente
 * (RNF-10 · canal push): la app móvil registra su token al iniciar sesión y
 * lo da de baja al cerrar, para que los avisos de RF-16, RF-17 y RF-35
 * lleguen como push real por Firebase Cloud Messaging.
 *
 * <p>El paciente sale siempre de la sesión (RN-08), nunca del body. Ambos
 * endpoints responden 204 sin body: el alta es idempotente (repetirla no
 * duplica; un token de otro dueño se reasigna) y la baja es best-effort
 * (siempre 204, incluso si el token no existe o es ajeno; sin 404).</p>
 */
@RestController
public class TokenFcmController {

    private final TokenFcmService tokenFcmService;

    public TokenFcmController(TokenFcmService tokenFcmService) {
        this.tokenFcmService = tokenFcmService;
    }

    /**
     * Registra (o reasigna, D2) el token del dispositivo del paciente autenticado.
     *
     * <p>Si dos registros concurrentes del mismo token nuevo pasan ambos el
     * findByToken (retry de la app al arrancar), el índice único de V7 rechaza
     * el segundo insert y su transacción se rollbackea al salir del service:
     * acá se reintenta una vez, para entonces la fila existe y el alta cae en
     * no-op o reasignación — el POST sigue respondiendo 204 (idempotente).</p>
     */
    @PostMapping("/api/notificaciones/dispositivos")
    public ResponseEntity<Void> registrarDispositivo(
            @AuthenticationPrincipal SesionDTO sesion,
            @Valid @RequestBody TokenFcmRequest request
    ) {
        try {
            tokenFcmService.registrar(sesion, request.token());
        } catch (DataIntegrityViolationException carrera) {
            tokenFcmService.registrar(sesion, request.token());
        }
        return ResponseEntity.noContent().build();
    }

    /** Da de baja el token (logout de la app); siempre 204, sin 404. */
    @DeleteMapping("/api/notificaciones/dispositivos")
    public ResponseEntity<Void> eliminarDispositivo(
            @AuthenticationPrincipal SesionDTO sesion,
            @Valid @RequestBody TokenFcmRequest request
    ) {
        tokenFcmService.eliminar(sesion, request.token());
        return ResponseEntity.noContent().build();
    }
}
