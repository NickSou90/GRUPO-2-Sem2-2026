package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.AltaUsuarioRequest;
import com.grupo2_sem2_2026.medisync.dto.EditarPerfilRequest;
import com.grupo2_sem2_2026.medisync.dto.PagedResponse;
import com.grupo2_sem2_2026.medisync.dto.PerfilDTO;
import com.grupo2_sem2_2026.medisync.dto.UsuarioDTO;
import com.grupo2_sem2_2026.medisync.dto.UsuarioFiltro;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.CorreoFueraDeDominioException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.EspecialidadInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.FallaServicioAuthException;
import com.grupo2_sem2_2026.medisync.exception.UsuarioDuplicadoException;
import com.grupo2_sem2_2026.medisync.exception.UsuarioInexistenteException;
import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import com.grupo2_sem2_2026.medisync.model.Genero;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.UsuarioService;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.util.UriComponentsBuilder;

import java.net.URI;

/**
 * API REST de gestión de usuarios y perfil.
 */
@RestController
@RequestMapping("/api/usuarios")
public class UsuarioController {

    private final UsuarioService usuarioService;

    public UsuarioController(UsuarioService usuarioService) {
        this.usuarioService = usuarioService;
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
     * POST /api/usuarios/{id}/reenviar-activacion — RF-27 (D-024): manda un enlace de activación
     * nuevo a una cuenta interna pendiente. 204; 404 si no existe; 409 si ya está activa.
     */
    @PostMapping("/{id}/reenviar-activacion")
    public ResponseEntity<Void> reenviarActivacion(@PathVariable Long id) {
        usuarioService.reenviarActivacion(id);
        return ResponseEntity.noContent().build();
    }

    /**
     * GET /api/usuarios — Listado paginado con filtros
     */
    @GetMapping
    public ResponseEntity<PagedResponse<UsuarioDTO>> listarUsuarios(
            @RequestParam(required = false) String nombre,
            @RequestParam(required = false) String cedula,
            @RequestParam(required = false) String correo,
            @RequestParam(required = false) Genero genero,
            @RequestParam(required = false) Perfil perfil,
            @RequestParam(required = false) DireccionOrden orden,
            Pageable pageable
    ) {
        UsuarioFiltro filtro = new UsuarioFiltro(nombre, cedula, correo, genero, perfil, orden);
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
     * GET /api/usuarios/perfil — RF-05: datos del perfil propio, para precargar
     * el formulario de edición (cualquier usuario autenticado).
     */
    @GetMapping("/perfil")
    public ResponseEntity<PerfilDTO> obtenerPerfil(@AuthenticationPrincipal SesionDTO sesion) {
        return ResponseEntity.ok(usuarioService.obtenerPerfil(sesion));
    }

    /**
     * PUT /api/usuarios/{id} — Edición de perfil autenticado
     */
    @PutMapping("/{id}")
    public ResponseEntity<PerfilDTO> editarPerfil(
            @PathVariable Long id,
            @AuthenticationPrincipal SesionDTO sesion,
            @RequestBody EditarPerfilRequest request
    ) {
        return ResponseEntity.ok(usuarioService.editarPerfil(sesion, id, request));
    }

    /**
     * DELETE /api/usuarios/{id} — RF-34 baja del usuario según RN-09 (lógica si tiene historial, física si no)
     */
    @DeleteMapping("/{id}")
    public ResponseEntity<Void> darBajaUsuario(
            @AuthenticationPrincipal SesionDTO sesion,
            @PathVariable Long id
    ) {
        usuarioService.darBajaUsuario(sesion, id);
        return ResponseEntity.noContent().build();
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
