package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.ReporteImportacionDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.dto.EsquemaCsv;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.ArchivoInvalidoException;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import com.grupo2_sem2_2026.medisync.service.CatalogoService;
import com.grupo2_sem2_2026.medisync.service.EsquemasImportacionCsv;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.bind.annotation.RequestPart;
import org.springframework.web.multipart.MultipartFile;

import java.util.List;

/**
 * API REST de importación masiva de especialidades, pacientes y consultorios.
 */
@RestController
@RequestMapping("/api/altaMasiva")
public class CsvImportController {

    private final CatalogoService catalogoService;
    private final AuthService authService;

    public CsvImportController(CatalogoService catalogoService, AuthService authService) {
        this.catalogoService = catalogoService;
        this.authService = authService;
    }

    @GetMapping("/formatos")
    public ResponseEntity<List<EsquemaCsv>> listarFormatos(
            @RequestHeader(HttpHeaders.AUTHORIZATION) String authorization
    ) {
        validarAdministrador(authorization);
        return ResponseEntity.ok(EsquemasImportacionCsv.FORMATOS);
    }

    @PostMapping(path = "/especialidad", consumes = "multipart/form-data")
    public ResponseEntity<ReporteImportacionDTO> importarEspecialidades(
            @RequestHeader(HttpHeaders.AUTHORIZATION) String authorization,
            @RequestPart("archivo") MultipartFile archivo
    ) {
        validarAdministrador(authorization);
        return ResponseEntity.ok(catalogoService.importarEspecialidadesCsv(archivo));
    }

    @PostMapping(path = "/paciente", consumes = "multipart/form-data")
    public ResponseEntity<ReporteImportacionDTO> importarPacientes(
            @RequestHeader(HttpHeaders.AUTHORIZATION) String authorization,
            @RequestPart("archivo") MultipartFile archivo
    ) {
        validarAdministrador(authorization);
        return ResponseEntity.ok(catalogoService.importarPacientesCsv(archivo));
    }

    @PostMapping(path = "/consultorios", consumes = "multipart/form-data")
    public ResponseEntity<ReporteImportacionDTO> importarConsultorios(
            @RequestHeader(HttpHeaders.AUTHORIZATION) String authorization,
            @RequestPart("archivo") MultipartFile archivo
    ) {
        validarAdministrador(authorization);
        return ResponseEntity.ok(catalogoService.importarConsultoriosCsv(archivo));
    }

    @ExceptionHandler(ArchivoInvalidoException.class)
    public ResponseEntity<ProblemDetail> archivoInvalido(ArchivoInvalidoException exception) {
        return problema(HttpStatus.BAD_REQUEST, "Archivo CSV inválido", exception.getMessage());
    }

    @ExceptionHandler(AccesoNoAutorizadoException.class)
    public ResponseEntity<ProblemDetail> accesoNoAutorizado(AccesoNoAutorizadoException exception) {
        return problema(HttpStatus.FORBIDDEN, "Acceso no autorizado", exception.getMessage());
    }

    private void validarAdministrador(String authorization) {
        SesionDTO sesion = authService.validarSesion(extraerToken(authorization));
        if (sesion == null || sesion.perfil() != Perfil.ADMINISTRADOR) {
            throw new AccesoNoAutorizadoException("Solo un administrador puede importar archivos CSV.");
        }
    }

    private String extraerToken(String authorization) {
        return authorization.regionMatches(true, 0, "Bearer ", 0, 7)
                ? authorization.substring(7).trim()
                : authorization.trim();
    }

    private ResponseEntity<ProblemDetail> problema(HttpStatus status, String title, String detail) {
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(status, detail);
        problem.setTitle(title);
        return ResponseEntity.status(status).body(problem);
    }
}
