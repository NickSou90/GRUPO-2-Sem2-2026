package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.AltaTurnoRequest;
import com.grupo2_sem2_2026.medisync.dto.DatosFormularioAltaDTO;
import com.grupo2_sem2_2026.medisync.dto.FiltroTurnosMedico;
import com.grupo2_sem2_2026.medisync.dto.ModificacionTurnoRequest;
import com.grupo2_sem2_2026.medisync.dto.PagedResponse;
import com.grupo2_sem2_2026.medisync.dto.PreviewSuspensionDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservaDeTurnoDTO;
import com.grupo2_sem2_2026.medisync.dto.SuspenderTurnoRequest;
import com.grupo2_sem2_2026.medisync.dto.TurnoDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.SolapamientoTurnoException;
import com.grupo2_sem2_2026.medisync.exception.TurnoInexistenteException;
import com.grupo2_sem2_2026.medisync.model.TipoSuspension;
import com.grupo2_sem2_2026.medisync.service.TurnoService;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;

/** API REST del ciclo de vida de turnos semanales. */
@RestController
@RequestMapping("/api/turnos")
public class TurnoController {

    private static final int TAMANO_MAXIMO_PAGINA = 100;
    private static final Map<String, String> ORDENES_PERMITIDOS = Map.of(
            "id", "id",
            "diaSemana", "dia",
            "horaInicio", "horaInicio",
            "horaFin", "horaFin",
            "capacidadMaxima", "cantidadCupos",
            "estado", "estadoTurno"
    );

    private final TurnoService turnoService;

    public TurnoController(TurnoService turnoService) {
        this.turnoService = turnoService;
    }

    @PostMapping
    public ResponseEntity<TurnoDTO> darAltaTurno(
            @RequestHeader(HttpHeaders.AUTHORIZATION) String authorization,
            @RequestBody AltaTurnoRequest request
    ) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(turnoService.darAltaTurno(token(authorization), request));
    }

    @GetMapping("/formulario-alta")
    public DatosFormularioAltaDTO obtenerDatosFormularioAlta(
            @RequestHeader(HttpHeaders.AUTHORIZATION) String authorization
    ) {
        return turnoService.obtenerDatosFormularioAlta(token(authorization));
    }

    @GetMapping
    public PagedResponse<TurnoDTO> listarTurnosPorConsultorio(
            @RequestHeader(HttpHeaders.AUTHORIZATION) String authorization,
            @RequestParam Long consultorioId,
            @RequestParam(defaultValue = "0") int pagina,
            @RequestParam(defaultValue = "20") int tamano,
            @RequestParam(defaultValue = "id,asc") String orden
    ) {
        Page<TurnoDTO> resultado = turnoService.listarTurnosPorConsultorio(
                token(authorization), consultorioId, pageable(pagina, tamano, orden)
        );
        return pagina(resultado);
    }

    @GetMapping("/mios")
    public PagedResponse<TurnoDTO> listarTurnosDelMedico(
            @RequestHeader(HttpHeaders.AUTHORIZATION) String authorization,
            @RequestParam(required = false) Integer minimoReservas,
            @RequestParam(required = false) Integer maximoReservas,
            @RequestParam(defaultValue = "0") int pagina,
            @RequestParam(defaultValue = "20") int tamano,
            @RequestParam(defaultValue = "id,asc") String orden
    ) {
        Page<TurnoDTO> resultado = turnoService.listarTurnosDelMedico(
                token(authorization), new FiltroTurnosMedico(minimoReservas, maximoReservas),
                pageable(pagina, tamano, orden)
        );
        return pagina(resultado);
    }

    @GetMapping("/{id}/pacientes")
    public List<ReservaDeTurnoDTO> listarPacientesDelTurno(
            @RequestHeader(HttpHeaders.AUTHORIZATION) String authorization,
            @PathVariable Long id,
            @RequestParam LocalDate fecha
    ) {
        return turnoService.listarPacientesDelTurno(token(authorization), id, fecha);
    }

    @PostMapping("/{id}/suspension/previsualizar")
    public PreviewSuspensionDTO previsualizarSuspension(
            @RequestHeader(HttpHeaders.AUTHORIZATION) String authorization,
            @PathVariable Long id,
            @RequestBody TipoSuspension tipo
    ) {
        return turnoService.previsualizarSuspension(token(authorization), id, tipo);
    }

    @PostMapping("/{id}/suspension/confirmar")
    public TurnoDTO suspenderTurno(
            @RequestHeader(HttpHeaders.AUTHORIZATION) String authorization,
            @PathVariable Long id,
            @RequestBody SuspenderTurnoRequest request
    ) {
        if (request == null || !id.equals(request.turnoId())) {
            throw new DatosInvalidosException("El turno del cuerpo debe coincidir con el turno de la ruta.");
        }
        return turnoService.suspenderTurno(token(authorization), request);
    }

    @PostMapping("/{id}/habilitacion")
    public TurnoDTO habilitarTurno(
            @RequestHeader(HttpHeaders.AUTHORIZATION) String authorization,
            @PathVariable Long id,
            @RequestBody ModificacionTurnoRequest cambios
    ) {
        return turnoService.habilitarTurno(token(authorization), id, cambios);
    }

    @ExceptionHandler(DatosInvalidosException.class)
    public ResponseEntity<ProblemDetail> datosInvalidos(DatosInvalidosException exception) {
        return problema(HttpStatus.BAD_REQUEST, "Datos de turno inválidos", exception.getMessage());
    }

    @ExceptionHandler(TurnoInexistenteException.class)
    public ResponseEntity<ProblemDetail> turnoInexistente(TurnoInexistenteException exception) {
        return problema(HttpStatus.NOT_FOUND, "Turno inexistente", exception.getMessage());
    }

    @ExceptionHandler(SolapamientoTurnoException.class)
    public ResponseEntity<ProblemDetail> turnoSolapado(SolapamientoTurnoException exception) {
        return problema(HttpStatus.CONFLICT, "Solapamiento de turno", exception.getMessage());
    }

    @ExceptionHandler(AccesoNoAutorizadoException.class)
    public ResponseEntity<ProblemDetail> accesoNoAutorizado(AccesoNoAutorizadoException exception) {
        return problema(HttpStatus.FORBIDDEN, "Acceso no autorizado", exception.getMessage());
    }

    private Pageable pageable(int pagina, int tamano, String orden) {
        if (pagina < 0 || tamano < 1 || tamano > TAMANO_MAXIMO_PAGINA) {
            throw new DatosInvalidosException("La página debe ser no negativa y el tamaño debe estar entre 1 y 100.");
        }
        String[] partesOrden = orden.split(",", -1);
        if (partesOrden.length > 2 || !ORDENES_PERMITIDOS.containsKey(partesOrden[0])) {
            throw new DatosInvalidosException("El campo de ordenamiento no está permitido.");
        }
        Sort.Direction direccion;
        try {
            direccion = partesOrden.length == 2
                    ? Sort.Direction.fromString(partesOrden[1])
                    : Sort.Direction.ASC;
        } catch (IllegalArgumentException exception) {
            throw new DatosInvalidosException("La dirección de orden debe ser asc o desc.");
        }
        return PageRequest.of(
                pagina, tamano, Sort.by(direccion, ORDENES_PERMITIDOS.get(partesOrden[0]))
        );
    }

    private PagedResponse<TurnoDTO> pagina(Page<TurnoDTO> resultado) {
        return new PagedResponse<>(
                resultado.getContent(), resultado.getNumber(), resultado.getSize(), resultado.getTotalElements()
        );
    }

    private String token(String authorization) {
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
