package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.CantidadDTO;
import com.grupo2_sem2_2026.medisync.dto.NotificacionDTO;
import com.grupo2_sem2_2026.medisync.dto.PagedResponse;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.service.NotificacionService;
import org.springframework.data.domain.Page;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * API REST de notificaciones de la interfaz (campana de la barra superior), para
 * cualquier usuario autenticado.
 */
@RestController
public class NotificacionController {

    private final NotificacionService notificacionService;

    public NotificacionController(NotificacionService notificacionService) {
        this.notificacionService = notificacionService;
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
