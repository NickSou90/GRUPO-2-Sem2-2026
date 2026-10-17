package com.grupo2_sem2_2026.medisync.dto;

import java.time.LocalDate;

/**
 * Renglón resumido del listado de la historia clínica
 * (RF-12 — HistoriaClinicaService.listarHistoriaClinica).
 */
public record ConsultaResumenDTO(Long id, LocalDate fecha, String nombreMedico,
                                 String especialidad, String diagnostico) {
}
