package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.EsquemaCsv;
import com.grupo2_sem2_2026.medisync.dto.ReporteImportacionDTO;
import com.grupo2_sem2_2026.medisync.exception.ArchivoInvalidoException;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

/**
 * CU 3.6 — Importación Masiva por CSV (caso de uso incluido), genérico para las
 * altas masivas de especialidades, pacientes, usuarios y consultorios (RF-25 a
 * RF-28). No es todo-o-nada: registra las filas válidas y reporta los rechazos;
 * cada servicio de dominio aporta su ProcesadorFilaCsv.
 */
@Service
public class CsvImportService {

    /**
     * Procesa el archivo según el esquema de columnas de la entidad.
     *
     * @throws ArchivoInvalidoException Flujo Alt. A — no es CSV, vacío o
     *                                 encabezado incorrecto (no se procesa ninguna fila)
     */
    public ReporteImportacionDTO importar(MultipartFile archivo, EsquemaCsv esquema,
                                          ProcesadorFilaCsv procesador) throws ArchivoInvalidoException {
        throw new UnsupportedOperationException("Sprint 1 — CU 3.6 Importación Masiva CSV");
    }
}
