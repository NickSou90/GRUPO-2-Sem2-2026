package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.ResultadoFila;
import org.springframework.stereotype.Component;

/**
 * Procesador de las filas del CSV de alta masiva de especialidades médicas
 * (CU 3.6 — CatalogoService.importarEspecialidadesCsv, RF-25).
 */
@Component
public class ProcesadorEspecialidadesCsv implements ProcesadorFilaCsv {

    @Override
    public ResultadoFila procesar(int numeroFila, String[] valores) {
        throw new UnsupportedOperationException("Sprint 1 — Alta de Especialidades");
    }
}
