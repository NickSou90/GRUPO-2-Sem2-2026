package com.grupo2_sem2_2026.medisync.dto;

import com.grupo2_sem2_2026.medisync.model.DiaSemana;

import java.time.LocalTime;

/**
 * Cambios de día y/u horario al habilitar un turno suspendido
 * (RF-22 — TurnoService.habilitarTurno; revalida solapamientos, RN-03).
 */
public record ModificacionTurnoRequest(DiaSemana diaSemana, LocalTime horaInicio, LocalTime horaFin) {
}
