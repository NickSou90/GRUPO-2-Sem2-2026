package com.grupo2_sem2_2026.medisync.dto;

/**
 * Una fila de CSV rechazada, con su número y motivo (CU 3.6 —
 * CsvImportService, ReporteImportacionDTO).
 */
public record RechazoDTO(int numeroFila, String motivo) {
}
