package com.grupo2_sem2_2026.medisync.dto;

import java.util.List;

/**
 * Cambios a una lista de antecedentes (enfermedades o alergias) que se aplican al
 * registrar la consulta. Agregar uno que ya está o quitar uno que no está no hace
 * nada; la comparación no distingue mayúsculas.
 *
 * @param agregar nombres a agregar ({@code null} = ninguno)
 * @param quitar  nombres a quitar ({@code null} = ninguno)
 */
public record CambiosAntecedentesRequest(List<String> agregar, List<String> quitar) {
}
