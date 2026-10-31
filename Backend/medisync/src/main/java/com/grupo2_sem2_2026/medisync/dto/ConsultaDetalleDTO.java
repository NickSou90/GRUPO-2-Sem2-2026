package com.grupo2_sem2_2026.medisync.dto;

import java.time.LocalDate;

/**
 * Detalle completo de una consulta de la historia clínica del paciente (RF-13): los
 * datos clínicos junto con el médico y la especialidad ya resueltos, para que el
 * cliente no tenga que consultar ids por separado. Los nombres de los campos clínicos
 * coinciden con los de {@link ConsultaDTO}.
 *
 * @param reservaId  reserva a la que corresponde la consulta
 * @param otrosDatos observaciones adicionales; {@code null} si el médico no cargó ninguna
 */
public record ConsultaDetalleDTO(Long id, Long reservaId, LocalDate fecha,
                                 ReservaDetalleDTO.MedicoResumen medico, EspecialidadDTO especialidad,
                                 String motivoConsulta, String diagnostico, String tratamientoIndicado,
                                 String instruccionesSeguimiento, String otrosDatos) {
}
