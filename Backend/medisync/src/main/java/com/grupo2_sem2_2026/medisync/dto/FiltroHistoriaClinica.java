package com.grupo2_sem2_2026.medisync.dto;

import com.grupo2_sem2_2026.medisync.model.DireccionOrden;

import java.time.LocalDate;

/**
 * Filtros del listado de la historia clínica por especialidad y fecha,
 * con ordenamiento (RF-12 — HistoriaClinicaService.listarHistoriaClinica).
 */
public record FiltroHistoriaClinica(Long especialidadId, LocalDate desde, LocalDate hasta,
                                    DireccionOrden orden, Long pacienteId) {
}
