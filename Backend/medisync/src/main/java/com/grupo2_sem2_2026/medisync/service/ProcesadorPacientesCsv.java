package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.ResultadoFila;
import org.springframework.stereotype.Component;

/**
 * Procesador de las filas del CSV de alta masiva de pacientes del padrón
 * (CU 3.6 — CatalogoService.importarPacientesCsv, RF-26).
 */
@Component
public class ProcesadorPacientesCsv implements ProcesadorFilaCsv {

    @Override
    public ResultadoFila procesar(int numeroFila, String[] valores) {
        throw new UnsupportedOperationException("Sprint 1 — Alta de Pacientes");
    }
}
