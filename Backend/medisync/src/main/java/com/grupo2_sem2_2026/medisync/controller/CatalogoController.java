package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.ConfigurarPasePrevioRequest;
import com.grupo2_sem2_2026.medisync.dto.EspecialidadDTO;
import com.grupo2_sem2_2026.medisync.dto.EspecialidadFiltro;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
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
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * API REST de catálogos administrativos.
 */
@RestController
@RequestMapping("/api/especialidades")
public class CatalogoController {

    private final CatalogoService catalogoService;

    public CatalogoController(CatalogoService catalogoService) {
        this.catalogoService = catalogoService;
    }

    @GetMapping
    public ResponseEntity<Page<EspecialidadDTO>> listarEspecialidades(
            @RequestHeader(HttpHeaders.AUTHORIZATION) String authorization,
            @RequestParam(required = false) String nombre,
            @RequestParam(required = false) Boolean requierePase,
            @RequestParam(required = false) DireccionOrden orden,
            Pageable pageable
    ) {
        String token = extraerToken(authorization);
        EspecialidadFiltro filtro = new EspecialidadFiltro(nombre, requierePase, orden);
        return ResponseEntity.ok(catalogoService.listarEspecialidades(token, filtro, pageable));
    }

    /**
     * RF-29 — el cliente solicita confirmación antes de invocar este cambio y
     * debe informar que la nueva regla solo aplica a reservas futuras.
     */
    @PatchMapping("/{id}/pase-previo")
    public ResponseEntity<EspecialidadDTO> configurarPasePrevio(
            @RequestHeader(HttpHeaders.AUTHORIZATION) String authorization,
            @PathVariable Long id,
            @RequestBody ConfigurarPasePrevioRequest request
    ) {
        String token = extraerToken(authorization);
        Boolean requierePase = request == null ? null : request.requierePase();
        return ResponseEntity.ok(catalogoService.configurarPasePrevio(token, id, requierePase));
    }

    @ExceptionHandler(DatosInvalidosException.class)
    public ResponseEntity<ProblemDetail> datosInvalidos(DatosInvalidosException exception) {
        return problema(HttpStatus.BAD_REQUEST, "Configuración inválida", exception.getMessage());
    }

    @ExceptionHandler(AccesoNoAutorizadoException.class)
    public ResponseEntity<ProblemDetail> accesoNoAutorizado(AccesoNoAutorizadoException exception) {
        return problema(HttpStatus.FORBIDDEN, "Acceso no autorizado", exception.getMessage());
    }

    @ExceptionHandler(EspecialidadInexistenteException.class)
    public ResponseEntity<ProblemDetail> especialidadInexistente(EspecialidadInexistenteException exception) {
        return problema(HttpStatus.NOT_FOUND, "Especialidad inexistente", exception.getMessage());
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
