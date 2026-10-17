package com.grupo2_sem2_2026.medisync.dto;

import com.grupo2_sem2_2026.medisync.model.DireccionOrden;

import java.time.LocalDate;

/**
 * Filtros del historial de reservas del paciente por especialidad y fecha
 * (RF-10 — ReservaService.listarReservas).
 */
public record FiltroReservasPaciente(Long especialidadId, LocalDate desde, LocalDate hasta,
                                     DireccionOrden orden) {
}
