package com.grupo2_sem2_2026.medisync.dto;

import java.util.List;

/**
 * Reporte de una importación masiva por CSV: total procesado, altas y
 * detalle de rechazos (CU 3.6, RF-25 a RF-28 — CsvImportService).
 */
public record ReporteImportacionDTO(int totalFilas, int filasDadasDeAlta,
                                     List<RechazoDTO> rechazos) {
}
