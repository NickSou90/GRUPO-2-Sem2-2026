package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.ResultadoFila;
import org.springframework.stereotype.Component;

/**
 * Procesador de las filas del CSV de alta masiva de usuarios internos
 * (CU 3.6 — UsuarioService.importarUsuariosCsv, RF-27).
 */
@Component
public class ProcesadorUsuariosCsv implements ProcesadorFilaCsv {

    @Override
    public ResultadoFila procesar(int numeroFila, String[] valores) {
        throw new UnsupportedOperationException("Sprint 1 — Alta de Usuarios");
    }
}
