package com.grupo2_sem2_2026.medisync.dto;

/**
 * Conteo de una estadística por descripción (RF-32 —
 * EstadisticasService.reservasPorEspecialidad / reservasPorTurno).
 */
public record ConteoDTO(String descripcion, long cantidad) {
}
