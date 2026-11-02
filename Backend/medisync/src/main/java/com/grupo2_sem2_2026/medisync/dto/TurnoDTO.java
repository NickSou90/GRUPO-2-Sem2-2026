package com.grupo2_sem2_2026.medisync.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import com.grupo2_sem2_2026.medisync.model.DiaSemana;
import com.grupo2_sem2_2026.medisync.model.EstadoTurno;

import java.time.LocalTime;
import java.util.List;

/**
 * Turno semanal devuelto por las operaciones de la agenda médica
 * (RF-18, RF-20, RF-21, RF-22, RF-24 — TurnoService). {@code horasDisponibles}
 * son las horas del turno sin reserva activa en una fecha concreta.
 * {@code cantidadReservas} solo viaja en el listado del médico (RF-18).
 */
public record TurnoDTO(Long id, DiaSemana diaSemana, LocalTime horaInicio, LocalTime horaFin,
                       Long medicoId, Long especialidadId, Long consultorioId,
                       int capacidadMaxima, EstadoTurno estado,
                       List<LocalTime> horasDisponibles,
                       @JsonInclude(JsonInclude.Include.NON_NULL) Long cantidadReservas) {

    public TurnoDTO(Long id, DiaSemana diaSemana, LocalTime horaInicio, LocalTime horaFin,
                    Long medicoId, Long especialidadId, Long consultorioId,
                    int capacidadMaxima, EstadoTurno estado, List<LocalTime> horasDisponibles) {
        this(id, diaSemana, horaInicio, horaFin, medicoId, especialidadId, consultorioId,
                capacidadMaxima, estado, horasDisponibles, null);
    }
}
