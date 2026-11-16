package com.grupo2_sem2_2026.medisync.dto;

import java.util.List;

/**
 * CU 2.2 — agenda de un turno dentro de una ventana de fechas ({@code GET /api/turnos/agenda}):
 * una entrada por cada fecha del día de semana del turno, con sus horas libres.
 */
public record AgendaTurnoDTO(Long turnoId, List<DiaAgendaDTO> dias) {
}
