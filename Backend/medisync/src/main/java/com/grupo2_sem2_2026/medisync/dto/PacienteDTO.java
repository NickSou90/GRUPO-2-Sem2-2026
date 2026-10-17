package com.grupo2_sem2_2026.medisync.dto;

/**
 * Paciente del padrón devuelto por el alta y las búsquedas
 * (RF-26 — CatalogoService.darAltaPaciente).
 */
public record PacienteDTO(Long id, String cedula, String nombre, String apellido,
                         String email, Long historiaClinicaId) {
}
