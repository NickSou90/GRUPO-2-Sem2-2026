package com.grupo2_sem2_2026.medisync.dto;

/**
 * Estadística de cancelaciones del administrador: reservas del período en todos los
 * estados ({@code totalReservas}) y cuántas de ellas están canceladas.
 */
public record ReservasCanceladasDTO(long totalReservas, long canceladas) {
}
