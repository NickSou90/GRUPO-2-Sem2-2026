package com.grupo2_sem2_2026.medisync.dto;

import com.grupo2_sem2_2026.medisync.model.EstadoReserva;

import java.time.LocalDate;
import java.time.LocalTime;

/**
 * Reserva del día encontrada por el funcionario para emitir su orden (CU 4.3).
 */
public record ReservaParaEmisionDTO(
        Long identificador,
        int numero,
        LocalDate fecha,
        LocalTime hora,
        String paciente,
        String cedula,
        String especialidad,
        String medico,
        String consultorio,
        EstadoReserva estado
) {
}
