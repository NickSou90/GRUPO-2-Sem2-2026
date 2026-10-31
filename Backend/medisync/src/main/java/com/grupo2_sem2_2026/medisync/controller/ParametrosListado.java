package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import org.springframework.data.domain.PageRequest;

/** Validación común de los parámetros de los listados paginados del paciente (RF-10 y RF-12). */
final class ParametrosListado {

    static final int TAMANO_MAXIMO_PAGINA = 100;

    private ParametrosListado() {
    }

    /** Página no negativa y tamaño entre 1 y {@value #TAMANO_MAXIMO_PAGINA}. */
    static PageRequest paginacion(int pagina, int tamano) {
        if (pagina < 0 || tamano < 1 || tamano > TAMANO_MAXIMO_PAGINA) {
            throw new DatosInvalidosException(
                    "La página debe ser no negativa y el tamaño debe estar entre 1 y " + TAMANO_MAXIMO_PAGINA + ".");
        }
        return PageRequest.of(pagina, tamano);
    }

    /** {@code ASC} o {@code DESC} sin distinguir mayúsculas; vacío significa "sin indicar". */
    static DireccionOrden direccion(String orden) {
        if (orden == null || orden.isBlank()) {
            return null;
        }
        try {
            return DireccionOrden.valueOf(orden.trim().toUpperCase());
        } catch (IllegalArgumentException exception) {
            throw new DatosInvalidosException("El orden debe ser ASC o DESC.");
        }
    }
}
