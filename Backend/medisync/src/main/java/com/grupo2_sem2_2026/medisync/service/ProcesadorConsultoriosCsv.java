package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.ResultadoFila;
import org.springframework.stereotype.Component;

/**
 * Procesador de las filas del CSV de alta masiva de consultorios
 * (CU 3.6 — CatalogoService.importarConsultoriosCsv, RF-28).
 */
@Component
public class ProcesadorConsultoriosCsv implements ProcesadorFilaCsv {

    @Override
    public ResultadoFila procesar(int numeroFila, String[] valores) {
        throw new UnsupportedOperationException("Sprint 1 — Alta de Consultorios");
    }
}
