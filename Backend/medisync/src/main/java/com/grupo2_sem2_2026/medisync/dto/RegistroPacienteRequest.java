package com.grupo2_sem2_2026.medisync.dto;

import com.fasterxml.jackson.annotation.JsonProperty;

/**
 * Datos del registro de cuenta de paciente (RF-07, CU 2.1 —
 * UsuarioService.registrarPaciente); nombre y apellido provienen del padrón (RN-10).
 *
 * @param aceptaPrivacidad el paciente marcó que leyó y acepta la política de privacidad
 *                         vigente (V20); sin {@code true} el registro se rechaza
 */
public record RegistroPacienteRequest(@JsonProperty("ci") String cedula, String email, String password,
                                      Boolean aceptaPrivacidad) {
}
