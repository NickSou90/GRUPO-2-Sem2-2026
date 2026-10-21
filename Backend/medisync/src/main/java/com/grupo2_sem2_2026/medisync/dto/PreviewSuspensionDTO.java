package com.grupo2_sem2_2026.medisync.dto;

import com.grupo2_sem2_2026.medisync.model.TipoSuspension;

import java.time.LocalDate;
import java.util.List;

/**
 * Previsualización de la suspensión de un turno: fecha de entrada en
 * vigor calculada, reservas confirmadas afectadas y su huella de confirmación
 * (RF-21, CU 4.2, pasos 4-5 — TurnoService.previsualizarSuspension, RN-11).
 */
public record PreviewSuspensionDTO(TurnoDTO turno, TipoSuspension tipo, LocalDate fechaEntradaEnVigor,
                                   List<ReservaDeTurnoDTO> reservasAfectadas,
                                   String huellaReservasConfirmadas) {
}
