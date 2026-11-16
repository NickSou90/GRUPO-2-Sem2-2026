package com.grupo2_sem2_2026.medisync.dto;

import java.time.LocalDate;

/**
 * Consulta médica completa de la historia clínica (RF-13, RF-15, RF-16 —
 * HistoriaClinicaService). {@code realizada} siempre es {@code true}: la
 * consulta queda realizada al registrarla (RF-15), no hay un paso aparte.
 */
public record ConsultaDTO(Long id, Long pacienteId, Long medicoId, Long especialidadId,
                          LocalDate fecha, String motivoConsulta, String diagnostico,
                          String tratamientoIndicado, String instruccionesSeguimiento,
                          String otrosDatos, boolean realizada) {
}
