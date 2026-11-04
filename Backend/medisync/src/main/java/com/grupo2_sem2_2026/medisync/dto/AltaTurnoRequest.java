package com.grupo2_sem2_2026.medisync.dto;

import com.grupo2_sem2_2026.medisync.model.DiaSemana;

import java.time.LocalTime;

/**
 * Datos de la confirmación del alta de un turno semanal
 * (RF-20, CU 4.1, pasos 3-7 — TurnoService.darAltaTurno). La cantidad máxima de
 * números no viaja: el backend la calcula a razón de 1 número cada 30 minutos.
 */
public record AltaTurnoRequest(DiaSemana diaSemana, LocalTime horaInicio, LocalTime horaFin,
                               Long medicoId, Long especialidadId, Long consultorioId) {
}
