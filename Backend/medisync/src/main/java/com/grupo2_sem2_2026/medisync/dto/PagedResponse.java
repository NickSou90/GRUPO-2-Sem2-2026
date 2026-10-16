package com.grupo2_sem2_2026.medisync.dto;

import java.util.List;

/**
 * Página de resultados de los listados con paginación (compartido —
 * firmas.md, tipos compartidos).
 */
public record PagedResponse<T>(List<T> contenido, int pagina, int tamano, long totalElementos) {
}
