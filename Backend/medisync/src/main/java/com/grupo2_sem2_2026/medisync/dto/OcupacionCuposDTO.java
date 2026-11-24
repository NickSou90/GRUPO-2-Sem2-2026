package com.grupo2_sem2_2026.medisync.dto;

/**
 * Estadística de ocupación del administrador: cupos que ofrecieron los turnos en el
 * período (cupos del turno × días en que estuvo disponible) y cuántos se reservaron
 * (reservas no canceladas).
 */
public record OcupacionCuposDTO(long cuposOfrecidos, long cuposReservados) {
}
