package com.grupo2_sem2_2026.medisync.dto;

/**
 * Resultado de procesar una fila del CSV: aceptada, o rechazada con su
 * motivo (CU 3.6 — CsvImportService, ProcesadorFilaCsv.procesar).
 */
public record ResultadoFila(boolean aceptada, String motivoRechazo) {
}
