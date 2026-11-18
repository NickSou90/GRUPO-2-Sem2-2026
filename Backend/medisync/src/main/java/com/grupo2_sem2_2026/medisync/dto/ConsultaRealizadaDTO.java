package com.grupo2_sem2_2026.medisync.dto;

import java.time.LocalDate;
import java.time.LocalTime;

/**
 * Consulta que registró el médico autenticado (GET /api/consultas/realizadas, sección
 * «Otorgar pase»). Trae los datos clínicos para mostrarlos sin otra llamada, y cuántos
 * pases originó.
 *
 * @param urlFotoPaciente URL firmada de la foto del paciente; {@code null} sin foto
 * @param admitePases     todavía se le pueden agregar pases (hasta 7 días después de la consulta)
 */
public record ConsultaRealizadaDTO(Long consultaId, Long reservaId, LocalDate fecha, LocalTime hora,
                                   Long pacienteId, String nombrePaciente, String cedulaPaciente,
                                   Long especialidadId, String especialidad, String urlFotoPaciente,
                                   String motivoConsulta, String diagnostico, String tratamientoIndicado,
                                   String instruccionesSeguimiento, String otrosDatos, long cantidadPases,
                                   boolean admitePases) {
}
