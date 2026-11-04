package com.grupo2_sem2_2026.medisync.dto;

import java.time.LocalDate;
import java.time.LocalTime;

/**
 * Turno, fecha y hora elegida para la reserva de una orden (RF-08, CU 2.2 —
 * ReservaService.reservarOrden); el paciente se identifica por el token (RN-08).
 */
public record ReservaRequest(Long turnoId, LocalDate fecha, LocalTime hora) {
}
