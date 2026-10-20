package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.AltaUsuarioRequest;
import com.grupo2_sem2_2026.medisync.dto.EditarPerfilRequest;
import com.grupo2_sem2_2026.medisync.dto.PagedResponse;
import com.grupo2_sem2_2026.medisync.dto.PerfilDTO;
import com.grupo2_sem2_2026.medisync.dto.RegistroPacienteRequest;
import com.grupo2_sem2_2026.medisync.dto.RegistroPacienteResponse;
import com.grupo2_sem2_2026.medisync.dto.UsuarioDTO;
import com.grupo2_sem2_2026.medisync.dto.UsuarioFiltro;
import com.grupo2_sem2_2026.medisync.exception.CorreoFueraDeDominioException;
import com.grupo2_sem2_2026.medisync.exception.CuentaYaRegistradaException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.EspecialidadInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.FallaServicioAuthException;
import com.grupo2_sem2_2026.medisync.exception.PacienteInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.UsuarioDuplicadoException;
import com.grupo2_sem2_2026.medisync.exception.UsuarioInexistenteException;
import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import com.grupo2_sem2_2026.medisync.model.Genero;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.UsuarioService;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.util.UriComponentsBuilder;

import java.net.URI;

/**
 * API REST de gestión de usuarios, autorregistro de pacientes y perfil.
 */
@RestController
@RequestMapping("/api/usuarios")
public class UsuarioController {

    private final UsuarioService usuarioService;

    public UsuarioController(UsuarioService usuarioService) {
        this.usuarioService = usuarioService;
    }

    @PostMapping("/registro-paciente")
    public ResponseEntity<RegistroPacienteResponse> registrarPaciente(
            @RequestBody RegistroPacienteRequest request
    ) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(usuarioService.registrarPaciente(request));
    }

    /**
     * POST /api/usuarios/internos — CU 3.3 Alta de Usuarios internos
     */
    @PostMapping("/internos")
    public ResponseEntity<UsuarioDTO> darAltaUsuario(
            @RequestBody AltaUsuarioRequest request,
            UriComponentsBuilder uriBuilder
    ) {
        UsuarioDTO creado = usuarioService.darAltaUsuario(request);
        URI location = uriBuilder.path("/api/usuarios/{id}").buildAndExpand(creado.id()).toUri();
        return ResponseEntity.created(location).body(creado);
    }

    /**
     * GET /api/usuarios — Listado paginado con filtros
     */
    @GetMapping
    public ResponseEntity<PagedResponse<UsuarioDTO>> listarUsuarios(
            @RequestParam(required = false) String nombre,
            @RequestParam(required = false) String cedula,
            @RequestParam(required = false) Genero genero,
            @RequestParam(required = false) Perfil perfil,
            @RequestParam(required = false) DireccionOrden orden,
            Pageable pageable
    ) {
        UsuarioFiltro filtro = new UsuarioFiltro(nombre, cedula, genero, perfil, orden);
        Page<UsuarioDTO> pagina = usuarioService.listarUsuarios(filtro, pageable);

        PagedResponse<UsuarioDTO> response = new PagedResponse<>(
                pagina.getContent(),
                pagina.getNumber(),
                pagina.getSize(),
                pagina.getTotalElements()
        );

        return ResponseEntity.ok(response);
    }

    /**
     * PUT /api/usuarios/{id} — Edición de perfil autenticado
     */
    @PutMapping("/{id}")
    public ResponseEntity<PerfilDTO> editarPerfil(
            @PathVariable Long id,
            @RequestHeader(value = HttpHeaders.AUTHORIZATION, required = false) String authorization,
            @RequestBody EditarPerfilRequest request
    ) {
        String token = extraerToken(authorization);
        return ResponseEntity.ok(usuarioService.editarPerfil(token, request));
    }

    /**
     * DELETE /api/usuarios/{id} — Baja de usuario (RN-09)
     */
    @DeleteMapping("/{id}")
    public ResponseEntity<Void> darBajaUsuario(@PathVariable Long id) {
        usuarioService.darBajaUsuario(id);
        return ResponseEntity.noContent().build();
    }

    private String extraerToken(String authorization) {
        if (authorization == null) return "";
        return authorization.regionMatches(true, 0, "Bearer ", 0, 7)
                ? authorization.substring(7).trim()
                : authorization.trim();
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

    @ExceptionHandler(DatosInvalidosException.class)
    public ResponseEntity<ProblemDetail> handleDatosInvalidos(DatosInvalidosException ex) {
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(HttpStatus.BAD_REQUEST, ex.getMessage());
        problem.setTitle("Datos inválidos");
        return ResponseEntity.badRequest().body(problem);
    }

    @ExceptionHandler(CorreoFueraDeDominioException.class)
    public ResponseEntity<ProblemDetail> handleCorreoFueraDeDominio(CorreoFueraDeDominioException ex) {
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(HttpStatus.BAD_REQUEST, ex.getMessage());
        problem.setTitle("Correo fuera de dominio");
        return ResponseEntity.badRequest().body(problem);
    }

    @ExceptionHandler(UsuarioDuplicadoException.class)
    public ResponseEntity<ProblemDetail> handleUsuarioDuplicado(UsuarioDuplicadoException ex) {
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(HttpStatus.CONFLICT, ex.getMessage());
        problem.setTitle("Usuario duplicado");
        return ResponseEntity.status(HttpStatus.CONFLICT).body(problem);
    }

    @ExceptionHandler(UsuarioInexistenteException.class)
    public ResponseEntity<ProblemDetail> handleUsuarioInexistente(UsuarioInexistenteException ex) {
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(HttpStatus.NOT_FOUND, ex.getMessage());
        problem.setTitle("Usuario inexistente");
        return ResponseEntity.status(HttpStatus.NOT_FOUND).body(problem);
    }

    @ExceptionHandler(EspecialidadInexistenteException.class)
    public ResponseEntity<ProblemDetail> handleEspecialidadInexistente(EspecialidadInexistenteException ex) {
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(HttpStatus.NOT_FOUND, ex.getMessage());
        problem.setTitle("Especialidad inexistente");
        return ResponseEntity.status(HttpStatus.NOT_FOUND).body(problem);
    }

    @ExceptionHandler(FallaServicioAuthException.class)
    public ResponseEntity<ProblemDetail> handleFallaServicioAuth(FallaServicioAuthException ex) {
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(HttpStatus.SERVICE_UNAVAILABLE, ex.getMessage());
        problem.setTitle("Falla del servicio de autenticación");
        return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE).body(problem);
    }
}
