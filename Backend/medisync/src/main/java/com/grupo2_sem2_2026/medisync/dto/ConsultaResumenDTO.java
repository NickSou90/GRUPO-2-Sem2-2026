package com.grupo2_sem2_2026.medisync.dto;

import java.time.LocalDate;

/**
 * Renglón resumido del listado de la historia clínica
 * (RF-12 — HistoriaClinicaService.listarHistoriaClinica).
 *
 * <p>{@code urlFotoMedico} es una URL firmada de corta duración (nula si no hay foto o no se
 * pudo firmar).</p>
 */
public record ConsultaResumenDTO(Long id, LocalDate fecha, String nombreMedico,
                                 String especialidad, String diagnostico, String urlFotoMedico) {

    /** Sin foto del médico. */
    public ConsultaResumenDTO(Long id, LocalDate fecha, String nombreMedico,
                              String especialidad, String diagnostico) {
        this(id, fecha, nombreMedico, especialidad, diagnostico, null);
    }
}
