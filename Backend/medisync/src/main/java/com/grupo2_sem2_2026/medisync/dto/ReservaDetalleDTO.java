package com.grupo2_sem2_2026.medisync.dto;

import com.grupo2_sem2_2026.medisync.model.EstadoReserva;

import java.time.LocalDate;
import java.time.LocalTime;

/**
 * Detalle de una reserva propia del paciente (RF-11): además de los datos de la
 * reserva trae el médico, la especialidad, el consultorio y el pase utilizado,
 * para que el cliente no tenga que resolver ids con otras llamadas.
 *
 * @param pase pase que habilitó la reserva; {@code null} si la especialidad no lo exige o si
 *             la reserva fue cancelada (el pase queda libre)
 */
public record ReservaDetalleDTO(Long id, EstadoReserva estado, LocalDate fecha, LocalTime hora,
                                int numeroEnTurno, Long turnoId, MedicoResumen medico,
                                EspecialidadDTO especialidad, ConsultorioDTO consultorio,
                                PaseResumen pase) {

    /** Médico que atiende en el turno. */
    public record MedicoResumen(Long id, String nombre, String apellido) {
    }

    /** Pase asociado a la reserva y hasta cuándo vale. */
    public record PaseResumen(Long id, LocalDate fechaVencimiento) {
    }
}
