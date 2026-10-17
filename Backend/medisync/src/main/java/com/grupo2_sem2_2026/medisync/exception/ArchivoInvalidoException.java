package com.grupo2_sem2_2026.medisync.exception;

/**
 * El archivo subido no es un CSV válido, está vacío o su encabezado no
 * coincide con el esquema esperado (CU 3.6, Flujo Alt. A — compartida por
 * las altas masivas; no se procesa ninguna fila).
 */
public class ArchivoInvalidoException extends RuntimeException {

    public ArchivoInvalidoException(String message) {
        super(message);
    }
}
