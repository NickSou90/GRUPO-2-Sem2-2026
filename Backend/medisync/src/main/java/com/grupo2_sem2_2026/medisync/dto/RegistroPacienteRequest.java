package com.grupo2_sem2_2026.medisync.dto;

import com.fasterxml.jackson.annotation.JsonProperty;

/**
 * Datos del registro de cuenta de paciente (RF-07, CU 2.1 —
 * UsuarioService.registrarPaciente); nombre y apellido provienen del padrón (RN-10).
 */
public record RegistroPacienteRequest(@JsonProperty("ci") String cedula, String email, String password) {
}
