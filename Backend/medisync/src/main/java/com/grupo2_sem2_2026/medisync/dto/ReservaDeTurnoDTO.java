package com.grupo2_sem2_2026.medisync.dto;

import com.grupo2_sem2_2026.medisync.model.EstadoReserva;

import java.time.LocalTime;

/**
 * Paciente con reserva y/u orden emitida para un turno y fecha dados
 * (RF-14 — TurnoService.listarPacientesDelTurno).
 *
 * <p>{@code urlFotoPaciente} es una URL firmada de corta duración (nula si no tiene foto o no
 * se pudo firmar).</p>
 */
public record ReservaDeTurnoDTO(Long reservaId, int numeroEnTurno,
                                String nombrePaciente, String cedulaPaciente,
                                EstadoReserva estado, Long pacienteId, LocalTime hora,
                                String urlFotoPaciente) {

    /** Sin foto del paciente. */
    public ReservaDeTurnoDTO(Long reservaId, int numeroEnTurno, String nombrePaciente,
                             String cedulaPaciente, EstadoReserva estado, Long pacienteId,
                             LocalTime hora) {
        this(reservaId, numeroEnTurno, nombrePaciente, cedulaPaciente, estado, pacienteId, hora, null);
    }
}
