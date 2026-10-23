package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.ConsultaDTO;
import com.grupo2_sem2_2026.medisync.dto.RegistrarConsultaRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.service.HistoriaClinicaService;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;

/**
 * API REST de la historia clínica del paciente (registro de consultas,
 * listado y detalle). Los errores de negocio los traduce el GlobalExceptionHandler.
 */
@RestController
public class HistoriaClinicaController {

    private final HistoriaClinicaService historiaClinicaService;

    public HistoriaClinicaController(HistoriaClinicaService historiaClinicaService) {
        this.historiaClinicaService = historiaClinicaService;
    }

    /** RF-16 — CU 5.1 Registrar datos de consulta médica. */
    @PostMapping("/api/consultas")
    public ResponseEntity<ConsultaDTO> registrarConsulta(
            @AuthenticationPrincipal SesionDTO sesion,
            @RequestBody RegistrarConsultaRequest request
    ) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(historiaClinicaService.registrarConsulta(sesion, request));
    }
}
