package com.grupo2_sem2_2026.medisync.dto;

/**
 * Orden emitida en ventanilla con su PDF on-demand
 * (RF-23, CU 4.3 — ReservaService.emitirOrden).
 */
public record OrdenDTO(String identificadorOrden, ReservaDTO reserva,
                       String nombreArchivo, byte[] pdf) {
}
