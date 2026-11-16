package com.grupo2_sem2_2026.medisync.dto;

import com.grupo2_sem2_2026.medisync.model.EstadoReserva;

import java.time.LocalDate;
import java.time.LocalTime;

/**
 * Reserva del día encontrada por el funcionario para emitir su orden (CU 4.3).
 *
 * <p>{@code urlFotoPaciente} y {@code urlFotoMedico} son URLs firmadas de corta duración
 * (nulas si no hay foto o no se pudo firmar).</p>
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
        EstadoReserva estado,
        String urlFotoPaciente,
        String urlFotoMedico
) {

    /** Sin fotos. */
    public ReservaParaEmisionDTO(Long identificador, int numero, LocalDate fecha, LocalTime hora,
                                 String paciente, String cedula, String especialidad, String medico,
                                 String consultorio, EstadoReserva estado) {
        this(identificador, numero, fecha, hora, paciente, cedula, especialidad, medico, consultorio,
                estado, null, null);
    }
}
