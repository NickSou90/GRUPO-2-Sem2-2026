package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.OtorgarPaseRequest;
import com.grupo2_sem2_2026.medisync.dto.PaseDTO;
import com.grupo2_sem2_2026.medisync.dto.PasePacienteDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.service.ReservaService;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/**
 * API REST de pases habilitantes (RF-17, CU 5.2). Los errores de negocio los
 * traduce el GlobalExceptionHandler.
 */
@RestController
@RequestMapping("/api/pases")
public class PaseController {

    private final ReservaService reservaService;

    public PaseController(ReservaService reservaService) {
        this.reservaService = reservaService;
    }

    /** GET /api/pases — el paciente ve sus pases y hasta cuándo valen (RN-02). */
    @GetMapping
    public ResponseEntity<List<PasePacienteDTO>> listarMisPases(@AuthenticationPrincipal SesionDTO sesion) {
        return ResponseEntity.ok(reservaService.listarPasesDelPaciente(sesion));
    }

    @PostMapping
    public ResponseEntity<PaseDTO> otorgarPase(
            @AuthenticationPrincipal SesionDTO sesion,
            @RequestBody OtorgarPaseRequest request
    ) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(reservaService.otorgarPase(sesion, request));
    }
}
