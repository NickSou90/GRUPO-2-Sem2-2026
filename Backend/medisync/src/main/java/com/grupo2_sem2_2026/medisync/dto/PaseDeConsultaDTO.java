package com.grupo2_sem2_2026.medisync.dto;

import com.grupo2_sem2_2026.medisync.model.EstadoPase;

import java.time.LocalDate;

/**
 * Pase originado en una consulta (GET y POST /api/consultas/{id}/pases).
 *
 * @param tipo {@link Tipo#RENOVACION} si es para la especialidad de la consulta;
 *             {@link Tipo#DERIVACION} si es para otra
 */
public record PaseDeConsultaDTO(Long id, EspecialidadDTO especialidad, LocalDate fechaVencimiento,
                                EstadoPase estado, Tipo tipo) {

    public enum Tipo { RENOVACION, DERIVACION }
}
