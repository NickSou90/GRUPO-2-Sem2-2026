package com.grupo2_sem2_2026.medisync.dto;

import com.grupo2_sem2_2026.medisync.model.EstadoReserva;

/**
 * Paciente con reserva y/u orden emitida para un turno y fecha dados
 * (RF-14 — TurnoService.listarPacientesDelTurno).
 */
public record ReservaDeTurnoDTO(String identificadorOrden, int numeroEnTurno,
                                String nombrePaciente, String cedulaPaciente,
                                EstadoReserva estado, Long pacienteId) {
}
