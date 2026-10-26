package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.ReporteImportacionDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.dto.EsquemaCsv;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.ArchivoInvalidoException;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.CatalogoService;
import com.grupo2_sem2_2026.medisync.service.EsquemasImportacionCsv;
import com.grupo2_sem2_2026.medisync.service.UsuarioService;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.bind.annotation.RequestPart;
import org.springframework.web.multipart.MultipartFile;

import java.util.List;

/**
 * API REST de importación masiva de especialidades, pacientes, consultorios y usuarios internos.
 */
@RestController
@RequestMapping("/api/altaMasiva")
public class CsvImportController {

    private final CatalogoService catalogoService;
    private final UsuarioService usuarioService;

    public CsvImportController(CatalogoService catalogoService, UsuarioService usuarioService) {
        this.catalogoService = catalogoService;
        this.usuarioService = usuarioService;
    }

    @GetMapping("/formatos")
    public ResponseEntity<List<EsquemaCsv>> listarFormatos(
            @AuthenticationPrincipal SesionDTO sesion
    ) {
        validarAdministrador(sesion);
        return ResponseEntity.ok(EsquemasImportacionCsv.FORMATOS);
    }

    @PostMapping(path = "/especialidad", consumes = "multipart/form-data")
    public ResponseEntity<ReporteImportacionDTO> importarEspecialidades(
            @AuthenticationPrincipal SesionDTO sesion,
            @RequestPart("archivo") MultipartFile archivo
    ) {
        validarAdministrador(sesion);
        return ResponseEntity.ok(catalogoService.importarEspecialidadesCsv(archivo));
    }

    @PostMapping(path = "/paciente", consumes = "multipart/form-data")
    public ResponseEntity<ReporteImportacionDTO> importarPacientes(
            @AuthenticationPrincipal SesionDTO sesion,
            @RequestPart("archivo") MultipartFile archivo
    ) {
        validarAdministrador(sesion);
        return ResponseEntity.ok(catalogoService.importarPacientesCsv(archivo));
    }

    @PostMapping(path = "/consultorios", consumes = "multipart/form-data")
    public ResponseEntity<ReporteImportacionDTO> importarConsultorios(
            @AuthenticationPrincipal SesionDTO sesion,
            @RequestPart("archivo") MultipartFile archivo
    ) {
        validarAdministrador(sesion);
        return ResponseEntity.ok(catalogoService.importarConsultoriosCsv(archivo));
    }

    @PostMapping(path = "/usuario", consumes = "multipart/form-data")
    public ResponseEntity<ReporteImportacionDTO> importarUsuarios(
            @AuthenticationPrincipal SesionDTO sesion,
            @RequestPart("archivo") MultipartFile archivo
    ) {
        validarAdministrador(sesion);
        return ResponseEntity.ok(usuarioService.importarUsuariosCsv(archivo));
    }

    @ExceptionHandler(ArchivoInvalidoException.class)
    public ResponseEntity<ProblemDetail> archivoInvalido(ArchivoInvalidoException exception) {
        return problema(HttpStatus.BAD_REQUEST, "Archivo CSV inválido", exception.getMessage());
    }

    @ExceptionHandler(AccesoNoAutorizadoException.class)
    public ResponseEntity<ProblemDetail> accesoNoAutorizado(AccesoNoAutorizadoException exception) {
        return problema(HttpStatus.FORBIDDEN, "Acceso no autorizado", exception.getMessage());
    }

    private void validarAdministrador(SesionDTO sesion) {
        if (sesion == null || sesion.perfil() != Perfil.ADMINISTRADOR) {
            throw new AccesoNoAutorizadoException("Solo un administrador puede importar archivos CSV.");
        }
    }

    private ResponseEntity<ProblemDetail> problema(HttpStatus status, String title, String detail) {
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(status, detail);
        problem.setTitle(title);
        return ResponseEntity.status(status).body(problem);
    }
}
