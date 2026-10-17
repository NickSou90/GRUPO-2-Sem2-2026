package com.grupo2_sem2_2026.medisync.dto;

import java.util.List;

/**
 * Formato esperado de un CSV de alta masiva: entidad y columnas en orden
 * (CU 3.6 — CsvImportService.importar). Reemplaza al enum del model,
 * que se elimina en A-M3.
 */
public record EsquemaCsv(String entidad, List<String> columnas) {
}
