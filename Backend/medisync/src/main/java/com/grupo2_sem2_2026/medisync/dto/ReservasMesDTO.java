package com.grupo2_sem2_2026.medisync.dto;

import java.time.Month;

/**
 * Cantidad de reservas de un mes del año calendario (RF-32 —
 * EstadisticasService.reservasPorMes).
 */
public record ReservasMesDTO(Month mes, long cantidadReservas) {
}
