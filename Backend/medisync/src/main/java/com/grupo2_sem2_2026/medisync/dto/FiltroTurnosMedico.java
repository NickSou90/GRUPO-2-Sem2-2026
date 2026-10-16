package com.grupo2_sem2_2026.medisync.dto;

/**
 * Filtro opcional por cantidad de reservas de los turnos del médico
 * autenticado (RF-18 — TurnoService.listarTurnosDelMedico).
 */
public record FiltroTurnosMedico(Integer minimoReservas, Integer maximoReservas) {
}
