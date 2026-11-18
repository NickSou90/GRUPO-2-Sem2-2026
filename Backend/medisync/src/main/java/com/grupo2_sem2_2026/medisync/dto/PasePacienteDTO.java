package com.grupo2_sem2_2026.medisync.dto;

import com.grupo2_sem2_2026.medisync.model.EstadoPase;

import java.time.LocalDate;

/**
 * Pase visto por su paciente (GET /api/pases): para qué especialidad es, hasta
 * cuándo vale, en qué estado está y qué médico lo otorgó.
 *
 * <p>{@code vigente} indica si hoy sirve para reservar: estado HABILITADO y
 * fecha de vencimiento hoy o posterior (misma regla que RN-02 al reservar). Un
 * pase HABILITADO con {@code vigente = false} está vencido: el estado VENCIDO
 * no se persiste, así que el backend lo calcula con la fecha de Montevideo.</p>
 *
 * @param medico nombre y apellido del médico que lo otorgó; {@code null} si no
 *               se pudo resolver
 */
public record PasePacienteDTO(Long id, EspecialidadDTO especialidad, LocalDate fechaVencimiento,
                              EstadoPase estado, boolean vigente, String medico) {
}
