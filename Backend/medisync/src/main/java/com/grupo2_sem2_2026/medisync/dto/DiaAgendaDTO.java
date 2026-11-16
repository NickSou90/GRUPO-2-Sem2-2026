package com.grupo2_sem2_2026.medisync.dto;

import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;

/**
 * Una fecha de la agenda de un turno con sus horas sin reserva activa ({@code yyyy-MM-dd} y
 * {@code HH:mm:ss} en el JSON). Una fecha sin cupo viaja con la lista vacía.
 */
public record DiaAgendaDTO(LocalDate fecha, List<LocalTime> horasDisponibles) {
}
