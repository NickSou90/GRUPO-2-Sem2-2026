package com.grupo2_sem2_2026.medisync.dto;

import java.time.LocalDate;
import java.time.LocalTime;

/**
 * Reserva a la que el médico todavía puede cargarle la consulta (GET
 * /api/consultas/pendientes): de uno de sus turnos, con la orden emitida en
 * ventanilla, de hoy o de un día anterior y sin consulta registrada. Lleva lo
 * necesario para abrir el formulario de la consulta.
 *
 * @param especialidadId especialidad del turno: un pase a ella es una renovación
 * @param consultorio número del consultorio («Consultorio 3»)
 * @param urlFotoPaciente URL firmada de la foto del paciente; {@code null} sin foto
 */
public record ReservaParaConsultaDTO(Long reservaId, Long turnoId, LocalDate fecha, LocalTime hora,
                                     int numeroEnTurno, Long pacienteId, String nombrePaciente,
                                     String cedulaPaciente, Long especialidadId, String especialidad,
                                     String consultorio,
                                     String urlFotoPaciente) {
}
