package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.AgregarPasesRequest;
import com.grupo2_sem2_2026.medisync.dto.AntecedentesPacienteDTO;
import com.grupo2_sem2_2026.medisync.dto.ConsultaRealizadaDTO;
import com.grupo2_sem2_2026.medisync.dto.ConsultaResumenDTO;
import com.grupo2_sem2_2026.medisync.dto.PaseDeConsultaDTO;
import com.grupo2_sem2_2026.medisync.dto.FiltroHistoriaClinica;
import com.grupo2_sem2_2026.medisync.dto.PagedResponse;
import org.springframework.data.domain.Page;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestParam;
import java.time.LocalDate;
import com.grupo2_sem2_2026.medisync.dto.ConsultaDTO;
import com.grupo2_sem2_2026.medisync.dto.ConsultaDetalleDTO;
import com.grupo2_sem2_2026.medisync.dto.RegistrarConsultaRequest;
import com.grupo2_sem2_2026.medisync.dto.ReservaParaConsultaDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import java.util.List;
import com.grupo2_sem2_2026.medisync.dto.AccesoHistoriaClinicaDTO;
import com.grupo2_sem2_2026.medisync.dto.FiltroAccesosHistoriaClinica;
import com.grupo2_sem2_2026.medisync.exception.ConsultaInexistenteException;
import com.grupo2_sem2_2026.medisync.model.RecursoHistoriaClinica;
import com.grupo2_sem2_2026.medisync.service.HistoriaClinicaService;
import com.grupo2_sem2_2026.medisync.service.RegistroAccesosHistoriaClinicaService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.security.access.AccessDeniedException;
import java.util.function.Supplier;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;

/**
 * API REST de la historia clínica del paciente (registro de consultas,
 * listado y detalle). Los errores de negocio los traduce el GlobalExceptionHandler.
 */
@RestController
public class HistoriaClinicaController {

    private static final Logger log = LoggerFactory.getLogger(HistoriaClinicaController.class);

    private final HistoriaClinicaService historiaClinicaService;
    private final RegistroAccesosHistoriaClinicaService registroAccesos;

    public HistoriaClinicaController(HistoriaClinicaService historiaClinicaService,
                                     RegistroAccesosHistoriaClinicaService registroAccesos) {
        this.historiaClinicaService = historiaClinicaService;
        this.registroAccesos = registroAccesos;
    }

    /** RF-16 — CU 5.1 Registrar datos de consulta médica. */
    @PostMapping("/api/consultas")
    public ResponseEntity<ConsultaDTO> registrarConsulta(
            @AuthenticationPrincipal SesionDTO sesion,
            @RequestBody RegistrarConsultaRequest request
    ) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(historiaClinicaService.registrarConsulta(sesion, request));
    }

    /**
     * CU 5.1 — «Crear consulta»: reservas del médico autenticado a las que puede
     * cargarle la consulta (orden emitida, del día de hoy, sin consulta registrada).
     */
    @GetMapping("/api/consultas/pendientes")
    public List<ReservaParaConsultaDTO> listarReservasParaConsulta(@AuthenticationPrincipal SesionDTO sesion) {
        return historiaClinicaService.listarReservasParaConsulta(sesion);
    }

    /**
     * CU 5.2 — «Otorgar pase»: consultas registradas por el médico autenticado.
     * {@code paciente} busca por nombre o cédula; {@code fecha} (ISO) deja solo las de ese día;
     * {@code orden} es {@code fecha} o {@code paciente}, con {@code ,asc} o {@code ,desc}
     * (por defecto, de la más reciente a la más vieja).
     */
    @GetMapping("/api/consultas/realizadas")
    public PagedResponse<ConsultaRealizadaDTO> listarConsultasRealizadas(
            @AuthenticationPrincipal SesionDTO sesion,
            @RequestParam(required = false) String paciente,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate fecha,
            @RequestParam(required = false) String orden,
            @RequestParam(defaultValue = "0") int pagina,
            @RequestParam(defaultValue = "20") int tamano
    ) {
        Page<ConsultaRealizadaDTO> resultado = historiaClinicaService.listarConsultasRealizadas(
                sesion, paciente, fecha,
                ParametrosListado.paginacion(pagina, tamano)
                        .withSort(ParametrosListado.ordenConsultasRealizadas(orden)));
        return new PagedResponse<>(
                resultado.getContent(), resultado.getNumber(), resultado.getSize(), resultado.getTotalElements()
        );
    }

    /** CU 5.2 — pases que originó una consulta del médico autenticado. */
    @GetMapping("/api/consultas/{id}/pases")
    public List<PaseDeConsultaDTO> listarPasesDeConsulta(
            @AuthenticationPrincipal SesionDTO sesion,
            @PathVariable Long id
    ) {
        return historiaClinicaService.listarPasesDeConsulta(sesion, id);
    }

    /** CU 5.2 — agrega pases a una consulta ya registrada (sin modificar sus datos clínicos). */
    @PostMapping("/api/consultas/{id}/pases")
    public ResponseEntity<List<PaseDeConsultaDTO>> agregarPases(
            @AuthenticationPrincipal SesionDTO sesion,
            @PathVariable Long id,
            @RequestBody AgregarPasesRequest request
    ) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(historiaClinicaService.agregarPases(sesion, id, request));
    }

    /**
     * RF-12: historia clínica del paciente autenticado. Filtros opcionales por especialidad
     * y por rango de fechas de la consulta (ISO, ambos inclusivos); {@code orden} es
     * {@code ASC} o {@code DESC} (por defecto, las más recientes primero).
     */
    @GetMapping("/api/historia-clinica/mia")
    public PagedResponse<ConsultaResumenDTO> listarHistoriaClinica(
            @AuthenticationPrincipal SesionDTO sesion,
            @RequestParam(required = false) Long especialidadId,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate desde,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate hasta,
            @RequestParam(required = false) String orden,
            @RequestParam(defaultValue = "0") int pagina,
            @RequestParam(defaultValue = "20") int tamano
    ) {
        Page<ConsultaResumenDTO> resultado = historiaClinicaService.listarHistoriaClinica(
                sesion,
                new FiltroHistoriaClinica(especialidadId, desde, hasta, ParametrosListado.direccion(orden), null),
                ParametrosListado.paginacion(pagina, tamano)
        );
        return new PagedResponse<>(
                resultado.getContent(), resultado.getNumber(), resultado.getSize(), resultado.getTotalElements()
        );
    }

    /**
     * RF-14: historia clínica de un paciente que el médico autenticado atendió o tiene
     * agendado. Mismos filtros que {@code /mia}.
     */
    @GetMapping("/api/historia-clinica/pacientes/{pacienteId}")
    public PagedResponse<ConsultaResumenDTO> listarHistoriaClinicaDePaciente(
            @AuthenticationPrincipal SesionDTO sesion,
            @PathVariable Long pacienteId,
            @RequestParam(required = false) Long especialidadId,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate desde,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate hasta,
            @RequestParam(required = false) String orden,
            @RequestParam(defaultValue = "0") int pagina,
            @RequestParam(defaultValue = "20") int tamano
    ) {
        Page<ConsultaResumenDTO> resultado = leerYRegistrar(sesion, RecursoHistoriaClinica.HISTORIA, pacienteId, null,
                () -> historiaClinicaService.listarHistoriaClinicaDePaciente(
                        sesion,
                        new FiltroHistoriaClinica(especialidadId, desde, hasta, ParametrosListado.direccion(orden), pacienteId),
                        ParametrosListado.paginacion(pagina, tamano)
                ));
        return new PagedResponse<>(
                resultado.getContent(), resultado.getNumber(), resultado.getSize(), resultado.getTotalElements()
        );
    }

    /**
     * Enfermedades y alergias de un paciente que el médico autenticado atendió o tiene
     * agendado (mismo acceso que su historia clínica).
     */
    @GetMapping("/api/historia-clinica/pacientes/{pacienteId}/antecedentes")
    public AntecedentesPacienteDTO obtenerAntecedentesDePaciente(
            @AuthenticationPrincipal SesionDTO sesion,
            @PathVariable Long pacienteId
    ) {
        return leerYRegistrar(sesion, RecursoHistoriaClinica.ANTECEDENTES, pacienteId, null,
                () -> historiaClinicaService.obtenerAntecedentes(sesion, pacienteId));
    }

    /** RF-13 y RF-14: detalle de una consulta, para su paciente o para un médico habilitado. */
    @GetMapping("/api/consultas/{id}")
    public ConsultaDetalleDTO obtenerDetalleConsulta(
            @AuthenticationPrincipal SesionDTO sesion,
            @PathVariable Long id
    ) {
        return leerYRegistrar(sesion, RecursoHistoriaClinica.CONSULTA, null, id,
                () -> historiaClinicaService.obtenerDetalleConsulta(sesion, id));
    }

    /**
     * Registro de accesos (V19), para el administrador: quién leyó qué historia clínica y los
     * intentos denegados, lo más reciente primero. Filtros opcionales: pacienteId, usuarioId (quién
     * leyó), pacienteCi (cédula), permitido (true/false) y desde/hasta (fechas ISO inclusivas, hora de Uruguay).
     */
    @GetMapping("/api/historia-clinica/accesos")
    public PagedResponse<AccesoHistoriaClinicaDTO> listarAccesos(
            @RequestParam(required = false) Long pacienteId,
            @RequestParam(required = false) String pacienteCi,
            @RequestParam(required = false) Long usuarioId,
            @RequestParam(required = false) Boolean permitido,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate desde,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate hasta,
            @RequestParam(defaultValue = "0") int pagina,
            @RequestParam(defaultValue = "20") int tamano
    ) {
        Page<AccesoHistoriaClinicaDTO> resultado = registroAccesos.listar(
                new FiltroAccesosHistoriaClinica(pacienteId, usuarioId, permitido, desde, hasta),
                pacienteCi,
                ParametrosListado.paginacion(pagina, tamano)
        );
        return new PagedResponse<>(
                resultado.getContent(), resultado.getNumber(), resultado.getSize(), resultado.getTotalElements()
        );
    }

    /** Quién consultó la historia clínica del paciente autenticado (solo accesos concedidos). */
    @GetMapping("/api/historia-clinica/mia/accesos")
    public PagedResponse<AccesoHistoriaClinicaDTO> listarAccesosAMiHistoria(
            @AuthenticationPrincipal SesionDTO sesion,
            @RequestParam(defaultValue = "0") int pagina,
            @RequestParam(defaultValue = "20") int tamano
    ) {
        Page<AccesoHistoriaClinicaDTO> resultado =
                registroAccesos.listarDelPaciente(sesion, ParametrosListado.paginacion(pagina, tamano));
        return new PagedResponse<>(
                resultado.getContent(), resultado.getNumber(), resultado.getSize(), resultado.getTotalElements()
        );
    }

    /**
     * Hace la lectura y después la registra (V19): concedida si respondió, denegada si el servicio
     * la rechazó por no corresponderle al usuario. Se registra fuera de la transacción de la
     * lectura (ver {@link RegistroAccesosHistoriaClinicaService}).
     */
    private <T> T leerYRegistrar(SesionDTO sesion, RecursoHistoriaClinica recurso, Long pacienteId, Long consultaId,
                                 Supplier<T> lectura) {
        T resultado;
        try {
            resultado = lectura.get();
        } catch (AccessDeniedException | ConsultaInexistenteException denegada) {
            registrarAcceso(sesion, recurso, pacienteId, consultaId, false);
            throw denegada;
        }
        registrarAcceso(sesion, recurso, pacienteId, consultaId, true);
        return resultado;
    }

    /** Un error al registrar no cambia la respuesta de la lectura, que ya se resolvió. */
    private void registrarAcceso(SesionDTO sesion, RecursoHistoriaClinica recurso, Long pacienteId, Long consultaId,
                                 boolean permitido) {
        try {
            registroAccesos.registrar(sesion, recurso, pacienteId, consultaId, permitido);
        } catch (RuntimeException falla) {
            log.error("No se pudo registrar el acceso a la historia clínica (usuario {}, recurso {}): {}",
                    sesion == null ? null : sesion.usuarioId(), recurso, falla.getMessage());
        }
    }

}
