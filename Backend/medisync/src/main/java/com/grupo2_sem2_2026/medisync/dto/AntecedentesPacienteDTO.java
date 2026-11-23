package com.grupo2_sem2_2026.medisync.dto;

import java.util.List;

/**
 * Enfermedades y alergias del paciente, cada lista en orden alfabético
 * (GET /api/historia-clinica/pacientes/{pacienteId}/antecedentes).
 */
public record AntecedentesPacienteDTO(List<String> enfermedades, List<String> alergias) {
}
