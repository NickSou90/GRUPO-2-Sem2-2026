package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.ResultadoFila;

/**
 * Contrato de procesamiento de una fila del CSV de alta masiva (CU 3.6 —
 * CsvImportService.importar): cada servicio de dominio aporta su
 * implementación con las validaciones y persistencia específicas de su entidad.
 */
public interface ProcesadorFilaCsv {

    /** Valida y persiste una fila; devuelve el resultado con motivo si fue rechazada. */
    ResultadoFila procesar(int numeroFila, String[] valores);
}
