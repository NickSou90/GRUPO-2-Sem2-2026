package com.grupo2_sem2_2026.medisync.dto;

/**
 * Confirmación del registro de paciente (RF-07): nombre y apellido tomados
 * del padrón (RN-10) se devuelven para la confirmación.
 */
public record RegistroPacienteResponse(Long usuarioId, String nombre, String apellido, String email) {
}
