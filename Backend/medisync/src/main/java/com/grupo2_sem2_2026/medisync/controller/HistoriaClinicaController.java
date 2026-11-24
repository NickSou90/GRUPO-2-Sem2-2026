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
import com.grupo2_sem2_2026.medisync.service.HistoriaClinicaService;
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

    private final HistoriaClinicaService historiaClinicaService;

    public HistoriaClinicaController(HistoriaClinicaService historiaClinicaService) {
        this.historiaClinicaService = historiaClinicaService;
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
     * CU 5.2 — «Otorgar pase»: consultas registradas por el médico autenticado, de la más
     * reciente a la más vieja. {@code paciente} busca por nombre o cédula; {@code fecha}
     * (ISO) deja solo las de ese día.
     */
    @GetMapping("/api/consultas/realizadas")
    public PagedResponse<ConsultaRealizadaDTO> listarConsultasRealizadas(
            @AuthenticationPrincipal SesionDTO sesion,
            @RequestParam(required = false) String paciente,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate fecha,
            @RequestParam(defaultValue = "0") int pagina,
            @RequestParam(defaultValue = "20") int tamano
    ) {
        Page<ConsultaRealizadaDTO> resultado = historiaClinicaService.listarConsultasRealizadas(
                sesion, paciente, fecha, ParametrosListado.paginacion(pagina, tamano));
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
        Page<ConsultaResumenDTO> resultado = historiaClinicaService.listarHistoriaClinicaDePaciente(
                sesion,
                new FiltroHistoriaClinica(especialidadId, desde, hasta, ParametrosListado.direccion(orden), pacienteId),
                ParametrosListado.paginacion(pagina, tamano)
        );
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
        return historiaClinicaService.obtenerAntecedentes(sesion, pacienteId);
    }

    /** RF-13 y RF-14: detalle de una consulta, para su paciente o para un médico habilitado. */
    @GetMapping("/api/consultas/{id}")
    public ConsultaDetalleDTO obtenerDetalleConsulta(
            @AuthenticationPrincipal SesionDTO sesion,
            @PathVariable Long id
    ) {
        return historiaClinicaService.obtenerDetalleConsulta(sesion, id);
    }

}
