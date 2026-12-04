package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.EstadoPrivacidadDTO;
import com.grupo2_sem2_2026.medisync.dto.RegistroPacienteRequest;
import com.grupo2_sem2_2026.medisync.dto.RegistroPacienteResponse;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.service.PrivacidadPacienteService;
import com.grupo2_sem2_2026.medisync.service.UsuarioService;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * API REST del padrón de pacientes.
 */
@RestController
@RequestMapping("/api/pacientes")
public class PacienteController {

    private final UsuarioService usuarioService;
    private final PrivacidadPacienteService privacidadService;

    public PacienteController(UsuarioService usuarioService, PrivacidadPacienteService privacidadService) {
        this.usuarioService = usuarioService;
        this.privacidadService = privacidadService;
    }

    /**
     * POST /api/pacientes/registro — CU 2.1 Registro de Paciente (público, PLAN §7).
     *
     * <p>Los errores los traduce GlobalExceptionHandler según el diagrama de
     * secuencia del CU: 400 datos inválidos, 404 cédula fuera del padrón
     * (PacienteInexistenteException) y 409 cuenta ya registrada.</p>
     */
    @PostMapping("/registro")
    public ResponseEntity<RegistroPacienteResponse> registrarPaciente(
            @RequestBody RegistroPacienteRequest request
    ) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(usuarioService.registrarPaciente(request));
    }

    /**
     * GET /api/pacientes/privacidad — qué versión de la política de privacidad aceptó el paciente
     * autenticado y si le falta aceptar la vigente (V20).
     */
    @GetMapping("/privacidad")
    public EstadoPrivacidadDTO estadoPrivacidad(@AuthenticationPrincipal SesionDTO sesion) {
        return privacidadService.estado(sesion);
    }

    /**
     * POST /api/pacientes/privacidad/aceptacion — el paciente autenticado acepta la política de
     * privacidad vigente (pacientes que ya tenían cuenta antes de V20).
     */
    @PostMapping("/privacidad/aceptacion")
    public EstadoPrivacidadDTO aceptarPrivacidad(@AuthenticationPrincipal SesionDTO sesion) {
        return privacidadService.aceptar(sesion);
    }
}
