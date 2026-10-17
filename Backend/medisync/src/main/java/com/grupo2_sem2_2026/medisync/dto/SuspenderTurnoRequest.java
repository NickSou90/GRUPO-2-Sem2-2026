package com.grupo2_sem2_2026.medisync.dto;

import com.grupo2_sem2_2026.medisync.model.TipoSuspension;

import java.time.LocalDate;

/**
 * Confirmación de la suspensión de un turno con la fecha de entrada en
 * vigor previsualizada (RF-21, CU 4.2, pasos 6-7 — TurnoService.suspenderTurno).
 */
public record SuspenderTurnoRequest(Long turnoId, TipoSuspension tipo, LocalDate fechaEnVigorConfirmada) {
}
