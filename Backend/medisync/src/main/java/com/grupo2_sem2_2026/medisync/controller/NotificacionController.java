package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.CantidadDTO;
import com.grupo2_sem2_2026.medisync.dto.NotificacionDTO;
import com.grupo2_sem2_2026.medisync.dto.PagedResponse;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.dto.TokenFcmRequest;
import com.grupo2_sem2_2026.medisync.service.NotificacionService;
import com.grupo2_sem2_2026.medisync.service.TokenFcmService;
import jakarta.validation.Valid;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.data.domain.Page;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * API REST de notificaciones: listado de notificaciones in-app del paciente
 * (RF-35) y registro/baja del token FCM del dispositivo del paciente para el
 * canal push real (RNF-10). El paciente sale siempre de la sesión, nunca del
 * body.
 */
@RestController
public class NotificacionController {

    private final NotificacionService notificacionService;
    private final TokenFcmService tokenFcmService;

    public NotificacionController(NotificacionService notificacionService, TokenFcmService tokenFcmService) {
        this.notificacionService = notificacionService;
        this.tokenFcmService = tokenFcmService;
    }

    /** RF-35: notificaciones del usuario autenticado, primero las más recientes. */
    @GetMapping("/api/notificaciones")
    public PagedResponse<NotificacionDTO> listarNotificaciones(
            @AuthenticationPrincipal SesionDTO sesion,
            @RequestParam(defaultValue = "0") int pagina,
            @RequestParam(defaultValue = "20") int tamano
    ) {
        Page<NotificacionDTO> resultado = notificacionService.listarNotificaciones(
                sesion, ParametrosListado.paginacion(pagina, tamano)
        );
        return new PagedResponse<>(
                resultado.getContent(), resultado.getNumber(), resultado.getSize(), resultado.getTotalElements()
        );
    }

    /**
     * RNF-10 · canal push (FCM) — Registra (o reasigna, D2) el token del
     * dispositivo del paciente autenticado; la app móvil lo usa al iniciar
     * sesión para que los avisos de RF-16, RF-17 y RF-35 lleguen como push.
     *
     * <p>Si dos registros concurrentes del mismo token nuevo pasan ambos el
     * findByToken (retry de la app al arrancar), el índice único de V9 rechaza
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

    /**
     * RNF-10 · canal push (FCM) — Da de baja el token del dispositivo del
     * paciente (logout de la app); siempre 204, sin 404: la baja es
     * best-effort y no revela si el token existe o es de otro paciente.
     */
    @DeleteMapping("/api/notificaciones/dispositivos")
    public ResponseEntity<Void> eliminarDispositivo(
            @AuthenticationPrincipal SesionDTO sesion,
            @Valid @RequestBody TokenFcmRequest request
    ) {
        tokenFcmService.eliminar(sesion, request.token());
        return ResponseEntity.noContent().build();
    }

    /** Cuántas notificaciones del usuario autenticado están sin leer (marca de la campana). */
    @GetMapping("/api/notificaciones/no-leidas")
    public CantidadDTO contarNoLeidas(@AuthenticationPrincipal SesionDTO sesion) {
        return new CantidadDTO(notificacionService.contarNoLeidas(sesion));
    }

    /** Marca como leídas todas las notificaciones del usuario autenticado (al abrir la campana). */
    @PostMapping("/api/notificaciones/leidas")
    public ResponseEntity<Void> marcarLeidas(@AuthenticationPrincipal SesionDTO sesion) {
        notificacionService.marcarLeidas(sesion);
        return ResponseEntity.noContent().build();
    }

    /** Borra una notificación de la bandeja del usuario autenticado (solo de la interfaz). */
    @DeleteMapping("/api/notificaciones/{id}")
    public ResponseEntity<Void> ocultar(@AuthenticationPrincipal SesionDTO sesion, @PathVariable Long id) {
        notificacionService.ocultar(sesion, id);
        return ResponseEntity.noContent().build();
    }

    /** Borra de la bandeja todas las notificaciones del usuario autenticado. */
    @DeleteMapping("/api/notificaciones")
    public ResponseEntity<Void> ocultarTodas(@AuthenticationPrincipal SesionDTO sesion) {
        notificacionService.ocultarTodas(sesion);
        return ResponseEntity.noContent().build();
    }
}
