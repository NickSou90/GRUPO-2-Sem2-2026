package com.grupo2_sem2_2026.medisync.dto;

/**
 * Paciente del padrón devuelto por el alta y las búsquedas
 * (RF-26 — CatalogoService.darAltaPaciente).
 *
 * <p>No lleva id de historia clínica: la historia no se persiste aparte, es el
 * conjunto de las consultas del paciente (Documento de Modelo de Datos §2.2).</p>
 */
public record PacienteDTO(Long id, String cedula, String nombre, String apellido, String email) {
}
