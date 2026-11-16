package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.AgendaTurnoDTO;
import com.grupo2_sem2_2026.medisync.dto.AltaTurnoRequest;
import com.grupo2_sem2_2026.medisync.dto.DatosFormularioAltaDTO;
import com.grupo2_sem2_2026.medisync.dto.FiltroTurnosMedico;
import com.grupo2_sem2_2026.medisync.dto.ModificacionTurnoRequest;
import com.grupo2_sem2_2026.medisync.dto.PagedResponse;
import com.grupo2_sem2_2026.medisync.dto.PreviewSuspensionDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservaDeTurnoDTO;
import com.grupo2_sem2_2026.medisync.dto.SuspenderTurnoRequest;
import com.grupo2_sem2_2026.medisync.dto.TurnoDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.SolapamientoTurnoException;
import com.grupo2_sem2_2026.medisync.exception.TurnoInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.TurnoNoSuspendidoException;
import com.grupo2_sem2_2026.medisync.model.EstadoTurno;
import com.grupo2_sem2_2026.medisync.model.TipoSuspension;
import com.grupo2_sem2_2026.medisync.service.TurnoService;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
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
            @AuthenticationPrincipal SesionDTO sesion,
            @RequestBody AltaTurnoRequest request
    ) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(turnoService.darAltaTurno(sesion, request));
    }

    @GetMapping("/formulario-alta")
    public DatosFormularioAltaDTO obtenerDatosFormularioAlta(
            @AuthenticationPrincipal SesionDTO sesion
    ) {
        return turnoService.obtenerDatosFormularioAlta(sesion);
    }

    @GetMapping
    public PagedResponse<TurnoDTO> listarTurnosPorConsultorio(
            @AuthenticationPrincipal SesionDTO sesion,
            @RequestParam Long consultorioId,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate fecha,
            @RequestParam(defaultValue = "0") int pagina,
            @RequestParam(defaultValue = "20") int tamano,
            @RequestParam(defaultValue = "id,asc") String orden
    ) {
        Page<TurnoDTO> resultado = turnoService.listarTurnosPorConsultorio(
                sesion, consultorioId, fecha, pageable(pagina, tamano, orden)
        );
        return pagina(resultado);
    }

    /** Listado general del funcionario (Suspender/Habilitar turno), opcionalmente de un estado. */
    @GetMapping("/todos")
    public PagedResponse<TurnoDTO> listarTodosLosTurnos(
            @AuthenticationPrincipal SesionDTO sesion,
            @RequestParam(required = false) EstadoTurno estado,
            @RequestParam(defaultValue = "0") int pagina,
            @RequestParam(defaultValue = "20") int tamano,
            @RequestParam(defaultValue = "id,asc") String orden
    ) {
        return pagina(turnoService.listarTodosLosTurnos(sesion, estado, null, pageable(pagina, tamano, orden)));
    }

    /** CU 2.2 (E1) — turnos HABILITADO de todos los consultorios, para elegir dónde reservar. */
    @GetMapping("/habilitados")
    public PagedResponse<TurnoDTO> listarTurnosHabilitados(
            @AuthenticationPrincipal SesionDTO sesion,
            @RequestParam(defaultValue = "0") int pagina,
            @RequestParam(defaultValue = "20") int tamano,
            @RequestParam(defaultValue = "id,asc") String orden
    ) {
        return pagina(turnoService.listarTurnosHabilitados(sesion, pageable(pagina, tamano, orden)));
    }

    /**
     * CU 2.2 (E2) — agenda de un lote de turnos: por cada fecha de su día de semana dentro de
     * [desde, hasta] (inclusive; por defecto hoy y los 27 días siguientes), sus horas libres.
     */
    @GetMapping("/agenda")
    public List<AgendaTurnoDTO> agendaDeLote(
            @AuthenticationPrincipal SesionDTO sesion,
            @RequestParam(required = false) List<Long> turnoIds,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate desde,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate hasta
    ) {
        return turnoService.agendaDeLote(sesion, turnoIds, desde, hasta);
    }

    @GetMapping("/mios")
    public PagedResponse<TurnoDTO> listarTurnosDelMedico(
            @AuthenticationPrincipal SesionDTO sesion,
            @RequestParam(required = false) Integer minimoReservas,
            @RequestParam(required = false) Integer maximoReservas,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate fecha,
            @RequestParam(defaultValue = "0") int pagina,
            @RequestParam(defaultValue = "20") int tamano,
            @RequestParam(defaultValue = "id,asc") String orden
    ) {
        Page<TurnoDTO> resultado = turnoService.listarTurnosDelMedico(
                sesion, new FiltroTurnosMedico(minimoReservas, maximoReservas), fecha,
                pageable(pagina, tamano, orden)
        );
        return pagina(resultado);
    }

    @GetMapping("/{id}/pacientes")
    public List<ReservaDeTurnoDTO> listarPacientesDelTurno(
            @AuthenticationPrincipal SesionDTO sesion,
            @PathVariable Long id,
            @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate fecha
    ) {
        return turnoService.listarPacientesDelTurno(sesion, id, fecha);
    }

    @PostMapping("/{id}/suspension/previsualizar")
    public PreviewSuspensionDTO previsualizarSuspension(
            @AuthenticationPrincipal SesionDTO sesion,
            @PathVariable Long id,
            @RequestBody TipoSuspension tipo
    ) {
        return turnoService.previsualizarSuspension(sesion, id, tipo);
    }

    @PostMapping("/{id}/suspension/confirmar")
    public TurnoDTO suspenderTurno(
            @AuthenticationPrincipal SesionDTO sesion,
            @PathVariable Long id,
            @RequestBody SuspenderTurnoRequest request
    ) {
        if (request == null || !id.equals(request.turnoId())) {
            throw new DatosInvalidosException("El turno del cuerpo debe coincidir con el turno de la ruta.");
        }
        return turnoService.suspenderTurno(sesion, request);
    }

    @PostMapping("/{id}/habilitacion")
    public TurnoDTO habilitarTurno(
            @AuthenticationPrincipal SesionDTO sesion,
            @PathVariable Long id,
            @RequestBody(required = false) ModificacionTurnoRequest cambios
    ) {
        return turnoService.habilitarTurno(sesion, id, cambios);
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

    @ExceptionHandler(TurnoNoSuspendidoException.class)
    public ResponseEntity<ProblemDetail> turnoNoSuspendido(TurnoNoSuspendidoException exception) {
        return problema(HttpStatus.CONFLICT, "Turno no suspendido", exception.getMessage());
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

    private ResponseEntity<ProblemDetail> problema(HttpStatus status, String title, String detail) {
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(status, detail);
        problem.setTitle(title);
        return ResponseEntity.status(status).body(problem);
    }
}
