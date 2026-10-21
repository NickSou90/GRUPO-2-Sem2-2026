package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.AltaConsultorioRequest;
import com.grupo2_sem2_2026.medisync.dto.AltaEspecialidadRequest;
import com.grupo2_sem2_2026.medisync.dto.ConfigurarPasePrevioRequest;
import com.grupo2_sem2_2026.medisync.dto.ConsultorioDTO;
import com.grupo2_sem2_2026.medisync.dto.ConsultorioFiltro;
import com.grupo2_sem2_2026.medisync.dto.EspecialidadDTO;
import com.grupo2_sem2_2026.medisync.dto.EspecialidadFiltro;
import com.grupo2_sem2_2026.medisync.dto.PagedResponse;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.ConsultorioDuplicadoException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.EspecialidadDuplicadaException;
import com.grupo2_sem2_2026.medisync.exception.EspecialidadInexistenteException;
import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import com.grupo2_sem2_2026.medisync.service.CatalogoService;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.util.UriComponentsBuilder;

import java.net.URI;

/**
 * API REST de catálogos administrativos (especialidades y consultorios,
 * individual y masivo, pase previo, listados).
 */
@RestController
@RequestMapping("/api")
public class CatalogoController {

    private final CatalogoService catalogoService;

    public CatalogoController(CatalogoService catalogoService) {
        this.catalogoService = catalogoService;
    }

    /**
     * POST /api/especialidades — CU 3.1 Alta de Especialidad
     */
    @PostMapping("/especialidades")
    public ResponseEntity<EspecialidadDTO> darAltaEspecialidad(
            @RequestBody AltaEspecialidadRequest request,
            UriComponentsBuilder uriBuilder
    ) {
        EspecialidadDTO response = catalogoService.darAltaEspecialidad(request);
        URI location = uriBuilder.path("/api/especialidades/{id}")
                .buildAndExpand(response.id())
                .toUri();
        return ResponseEntity.created(location).body(response);
    }

    /**
     * GET /api/especialidades — Listado paginado con filtros
     */
    @GetMapping("/especialidades")
    public ResponseEntity<PagedResponse<EspecialidadDTO>> listarEspecialidades(
            @RequestHeader(HttpHeaders.AUTHORIZATION) String authorization,
            @RequestParam(required = false) String nombre,
            @RequestParam(required = false) Boolean requierePase,
            @RequestParam(required = false) DireccionOrden orden,
            Pageable pageable
    ) {
        String token = extraerToken(authorization);
        EspecialidadFiltro filtro = new EspecialidadFiltro(nombre, requierePase, orden);
        Page<EspecialidadDTO> pagina = catalogoService.listarEspecialidades(token, filtro, pageable);

        PagedResponse<EspecialidadDTO> response = new PagedResponse<>(
                pagina.getContent(),
                pagina.getNumber(),
                pagina.getSize(),
                pagina.getTotalElements()
        );

        return ResponseEntity.ok(response);
    }

    /**
     * RF-29 — el cliente solicita confirmación antes de invocar este cambio y
     * debe informar que la nueva regla solo aplica a reservas futuras.
     */
    @PatchMapping("/especialidades/{id}/pase-previo")
    public ResponseEntity<EspecialidadDTO> configurarPasePrevio(
            @RequestHeader(HttpHeaders.AUTHORIZATION) String authorization,
            @PathVariable Long id,
            @RequestBody ConfigurarPasePrevioRequest request
    ) {
        String token = extraerToken(authorization);
        Boolean requierePase = request == null ? null : request.requierePase();
        return ResponseEntity.ok(catalogoService.configurarPasePrevio(token, id, requierePase));
    }

    /**
     * POST /api/consultorios — CU 3.4 Alta de Consultorio
     */
    @PostMapping("/consultorios")
    public ResponseEntity<ConsultorioDTO> darAltaConsultorio(
            @RequestBody AltaConsultorioRequest request,
            UriComponentsBuilder uriBuilder
    ) {
        ConsultorioDTO response = catalogoService.darAltaConsultorio(request);
        URI location = uriBuilder.path("/api/consultorios/{id}")
                .buildAndExpand(response.id())
                .toUri();
        return ResponseEntity.created(location).body(response);
    }

    /**
     * GET /api/consultorios — Listado paginado con filtros
     */
    @GetMapping("/consultorios")
    public ResponseEntity<PagedResponse<ConsultorioDTO>> listarConsultorios(
            @RequestParam(required = false) Integer piso,
            @RequestParam(required = false) Integer numero,
            @RequestParam(required = false) Long consultorioId,
            @RequestParam(required = false) DireccionOrden orden,
            Pageable pageable
    ) {
        ConsultorioFiltro filtro = new ConsultorioFiltro(piso, numero, consultorioId, orden);
        Page<ConsultorioDTO> pagina = catalogoService.listarConsultorios(filtro, pageable);

        PagedResponse<ConsultorioDTO> response = new PagedResponse<>(
                pagina.getContent(),
                pagina.getNumber(),
                pagina.getSize(),
                pagina.getTotalElements()
        );

        return ResponseEntity.ok(response);
    }

    @ExceptionHandler(DatosInvalidosException.class)
    public ResponseEntity<ProblemDetail> handleDatosInvalidos(DatosInvalidosException ex) {
        return problema(HttpStatus.BAD_REQUEST, "Datos inválidos", ex.getMessage());
    }

    @ExceptionHandler(EspecialidadDuplicadaException.class)
    public ResponseEntity<ProblemDetail> handleEspecialidadDuplicada(EspecialidadDuplicadaException ex) {
        return problema(HttpStatus.CONFLICT, "Especialidad duplicada", ex.getMessage());
    }

    @ExceptionHandler(ConsultorioDuplicadoException.class)
    public ResponseEntity<ProblemDetail> handleConsultorioDuplicado(ConsultorioDuplicadoException ex) {
        return problema(HttpStatus.CONFLICT, "Consultorio duplicado", ex.getMessage());
    }

    @ExceptionHandler(AccesoNoAutorizadoException.class)
    public ResponseEntity<ProblemDetail> handleAccesoNoAutorizado(AccesoNoAutorizadoException ex) {
        return problema(HttpStatus.FORBIDDEN, "Acceso no autorizado", ex.getMessage());
    }

    @ExceptionHandler(EspecialidadInexistenteException.class)
    public ResponseEntity<ProblemDetail> handleEspecialidadInexistente(EspecialidadInexistenteException ex) {
        return problema(HttpStatus.NOT_FOUND, "Especialidad inexistente", ex.getMessage());
    }

    private ResponseEntity<ProblemDetail> problema(HttpStatus status, String title, String detail) {
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(status, detail);
        problem.setTitle(title);
        return ResponseEntity.status(status).body(problem);
    }

    private String extraerToken(String authorization) {
        return authorization.regionMatches(true, 0, "Bearer ", 0, 7)
                ? authorization.substring(7).trim()
                : authorization.trim();
    }
}
