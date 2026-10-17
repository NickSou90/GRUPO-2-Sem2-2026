package com.grupo2_sem2_2026.medisync.dto;

import com.grupo2_sem2_2026.medisync.model.EstadoReserva;

import java.time.LocalDate;

/**
 * Reserva de orden devuelta por las operaciones del ciclo de la orden
 * (RF-08, RF-10, RF-11 — ReservaService).
 */
public record ReservaDTO(Long id, String identificadorOrden, Long pacienteId, Long medicoId,
                         Long especialidadId, Long turnoId, LocalDate fecha,
                         int numeroEnTurno, EstadoReserva estado) {
}
