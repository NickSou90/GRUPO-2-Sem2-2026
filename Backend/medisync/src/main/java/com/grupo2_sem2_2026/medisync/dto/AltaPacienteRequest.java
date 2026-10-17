package com.grupo2_sem2_2026.medisync.dto;

/**
 * Datos del alta de un paciente en el padrón (RF-26, CU 3.2 —
 * CatalogoService.darAltaPaciente); no crea cuenta de acceso (RF-07).
 */
public record AltaPacienteRequest(String cedula, String nombre, String apellido, String email) {
}
