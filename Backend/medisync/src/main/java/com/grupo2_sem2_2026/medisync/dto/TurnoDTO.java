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
 * {@code nombreMedico} y {@code urlFotoMedico} solo viajan en el listado por consultorio
 * (RF-24), que es el que usa el paciente para elegir médico al reservar; la URL es firmada y
 * de corta duración (nula si no hay foto o no se pudo firmar).
 */
public record TurnoDTO(Long id, DiaSemana diaSemana, LocalTime horaInicio, LocalTime horaFin,
                       Long medicoId, Long especialidadId, Long consultorioId,
                       int capacidadMaxima, EstadoTurno estado,
                       List<LocalTime> horasDisponibles,
                       @JsonInclude(JsonInclude.Include.NON_NULL) Long cantidadReservas,
                       @JsonInclude(JsonInclude.Include.NON_NULL) String nombreMedico,
                       @JsonInclude(JsonInclude.Include.NON_NULL) String urlFotoMedico) {

    public TurnoDTO(Long id, DiaSemana diaSemana, LocalTime horaInicio, LocalTime horaFin,
                    Long medicoId, Long especialidadId, Long consultorioId,
                    int capacidadMaxima, EstadoTurno estado, List<LocalTime> horasDisponibles,
                    Long cantidadReservas) {
        this(id, diaSemana, horaInicio, horaFin, medicoId, especialidadId, consultorioId,
                capacidadMaxima, estado, horasDisponibles, cantidadReservas, null, null);
    }

    public TurnoDTO(Long id, DiaSemana diaSemana, LocalTime horaInicio, LocalTime horaFin,
                    Long medicoId, Long especialidadId, Long consultorioId,
                    int capacidadMaxima, EstadoTurno estado, List<LocalTime> horasDisponibles) {
        this(id, diaSemana, horaInicio, horaFin, medicoId, especialidadId, consultorioId,
                capacidadMaxima, estado, horasDisponibles, null);
    }
}
