package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.RegistroPacienteRequest;
import com.grupo2_sem2_2026.medisync.dto.RegistroPacienteResponse;
import com.grupo2_sem2_2026.medisync.exception.CuentaYaRegistradaException;
import com.grupo2_sem2_2026.medisync.exception.PacienteInexistenteException;
import com.grupo2_sem2_2026.medisync.service.UsuarioService;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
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

    public PacienteController(UsuarioService usuarioService) {
        this.usuarioService = usuarioService;
    }

    /**
     * POST /api/pacientes/registro — CU 2.1 Registro de Paciente (público, PLAN §7).
     */
    @PostMapping("/registro")
    public ResponseEntity<RegistroPacienteResponse> registrarPaciente(
            @RequestBody RegistroPacienteRequest request
    ) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(usuarioService.registrarPaciente(request));
    }

    @ExceptionHandler({PacienteInexistenteException.class, CuentaYaRegistradaException.class})
    public ResponseEntity<ProblemDetail> ocultarEstadoDeRegistro() {
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(
                HttpStatus.BAD_REQUEST,
                "No fue posible validar los datos de registro."
        );
        problem.setTitle("Registro de paciente no completado");
        return ResponseEntity.badRequest().body(problem);
    }
}
