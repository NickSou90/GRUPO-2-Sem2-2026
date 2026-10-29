package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.ReservaDTO;
import com.grupo2_sem2_2026.medisync.dto.OrdenDTO;
import com.grupo2_sem2_2026.medisync.dto.PagedResponse;
import com.grupo2_sem2_2026.medisync.dto.ReservaParaEmisionDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservaRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.CapacidadTurnoAgotadaException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.PaseRequeridoException;
import com.grupo2_sem2_2026.medisync.exception.ReservaNoPermitidaException;
import com.grupo2_sem2_2026.medisync.exception.TurnoInexistenteException;
import com.grupo2_sem2_2026.medisync.service.ReservaService;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * API REST de reservas de orden.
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

    @ExceptionHandler(DatosInvalidosException.class)
    public ResponseEntity<ProblemDetail> datosInvalidos(DatosInvalidosException exception) {
        return problema(HttpStatus.BAD_REQUEST, "Datos de reserva inválidos", exception.getMessage());
    }

    @ExceptionHandler(TurnoInexistenteException.class)
    public ResponseEntity<ProblemDetail> turnoNoDisponible(TurnoInexistenteException exception) {
        return problema(HttpStatus.NOT_FOUND, "Turno no disponible", exception.getMessage());
    }

    @ExceptionHandler({
            CapacidadTurnoAgotadaException.class,
            PaseRequeridoException.class,
            ReservaNoPermitidaException.class
    })
    public ResponseEntity<ProblemDetail> reservaNoPermitida(RuntimeException exception) {
        return problema(HttpStatus.CONFLICT, "No se pudo reservar el turno", exception.getMessage());
    }

    private ResponseEntity<ProblemDetail> problema(HttpStatus status, String title, String detail) {
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(status, detail);
        problem.setTitle(title);
        return ResponseEntity.status(status).body(problem);
    }
}
