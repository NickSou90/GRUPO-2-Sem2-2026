package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.FiltroReservasPaciente;
import com.grupo2_sem2_2026.medisync.dto.OrdenDTO;
import com.grupo2_sem2_2026.medisync.dto.PagedResponse;
import com.grupo2_sem2_2026.medisync.dto.ReservaDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservaDetalleDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservaParaEmisionDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservaRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.service.ReservaService;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.time.LocalDate;

/**
 * API REST de reservas de orden. Los errores de negocio los traduce el
 * GlobalExceptionHandler (un solo formato para toda la API).
 */
@RestController
@RequestMapping("/api/reservas")
public class ReservaController {

    private final ReservaService reservaService;

    public ReservaController(ReservaService reservaService) {
        this.reservaService = reservaService;
    }

    @GetMapping("/pendientes-emision")
    public ResponseEntity<PagedResponse<ReservaParaEmisionDTO>> buscarPendientesDeEmision(
            @AuthenticationPrincipal SesionDTO sesion,
            @RequestParam(required = false) Long identificador,
            @RequestParam(required = false) String nombre,
            @RequestParam(required = false) String cedula,
            @RequestParam(required = false) String medico,
            Pageable pageable
    ) {
        Page<ReservaParaEmisionDTO> pagina = reservaService.buscarPendientesDeEmision(
                sesion, identificador, nombre, cedula, medico, pageable
        );
        return ResponseEntity.ok(new PagedResponse<>(
                pagina.getContent(),
                pagina.getNumber(),
                pagina.getSize(),
                pagina.getTotalElements()
        ));
    }

    @PostMapping
    public ResponseEntity<ReservaDTO> reservarOrden(
            @AuthenticationPrincipal SesionDTO sesion,
            @RequestBody ReservaRequest request
    ) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(reservaService.reservarOrden(sesion, request));
    }

    @PostMapping("/{identificadorOrden}/emitir")
    public ResponseEntity<OrdenDTO> emitirOrden(
            @AuthenticationPrincipal SesionDTO sesion,
            @PathVariable Long identificadorOrden
    ) {
        return ResponseEntity.ok(reservaService.emitirOrden(sesion, identificadorOrden));
    }

    /**
     * RF-10: historial de reservas del paciente autenticado. Filtros opcionales por
     * especialidad y por rango de fechas de la consulta (ISO, ambos inclusivos);
     * {@code orden} es {@code ASC} o {@code DESC} (por defecto, las más recientes primero).
     */
    @GetMapping
    public PagedResponse<ReservaDetalleDTO> listarReservas(
            @AuthenticationPrincipal SesionDTO sesion,
            @RequestParam(required = false) Long especialidadId,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate desde,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate hasta,
            @RequestParam(required = false) String orden,
            @RequestParam(defaultValue = "0") int pagina,
            @RequestParam(defaultValue = "20") int tamano
    ) {
        Page<ReservaDetalleDTO> resultado = reservaService.listarReservas(
                sesion,
                new FiltroReservasPaciente(especialidadId, desde, hasta, ParametrosListado.direccion(orden)),
                ParametrosListado.paginacion(pagina, tamano)
        );
        return new PagedResponse<>(
                resultado.getContent(), resultado.getNumber(), resultado.getSize(), resultado.getTotalElements()
        );
    }

    /** RF-11: detalle de una reserva propia. */
    @GetMapping("/{id}")
    public ResponseEntity<ReservaDetalleDTO> obtenerReserva(
            @AuthenticationPrincipal SesionDTO sesion,
            @PathVariable Long id
    ) {
        return ResponseEntity.ok(reservaService.obtenerReserva(sesion, id));
    }

    /** RF-09: cancela una reserva propia (RN-05, RN-13). */
    @DeleteMapping("/{id}")
    public ResponseEntity<Void> cancelarReserva(
            @AuthenticationPrincipal SesionDTO sesion,
            @PathVariable Long id
    ) {
        reservaService.cancelarReserva(sesion, id);
        return ResponseEntity.noContent().build();
    }
}
