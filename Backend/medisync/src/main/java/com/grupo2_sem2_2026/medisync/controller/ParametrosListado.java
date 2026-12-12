package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;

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

    /**
     * Orden de las consultas realizadas del médico (CU 5.2): {@code fecha} o {@code paciente},
     * con {@code ,asc} o {@code ,desc} (por defecto {@code asc}). Vacío devuelve un orden sin
     * criterios, y el servicio aplica el suyo. Los empates se resuelven por fecha y hora.
     */
    static Sort ordenConsultasRealizadas(String orden) {
        if (orden == null || orden.isBlank()) {
            return Sort.unsorted();
        }
        String[] partes = orden.trim().split(",", -1);
        if (partes.length > 2) {
            throw new DatosInvalidosException("El campo de ordenamiento no está permitido.");
        }
        Sort.Direction direccion;
        try {
            direccion = partes.length == 2 ? Sort.Direction.fromString(partes[1].trim()) : Sort.Direction.ASC;
        } catch (IllegalArgumentException exception) {
            throw new DatosInvalidosException("La dirección de orden debe ser asc o desc.");
        }
        Sort porFecha = Sort.by(direccion, "reserva.fecha", "reserva.hora", "id");
        return switch (partes[0].trim()) {
            case "fecha" -> porFecha;
            case "paciente" -> Sort.by(direccion, "reserva.paciente.nombre", "reserva.paciente.apellido")
                    .and(Sort.by(Sort.Direction.DESC, "reserva.fecha", "reserva.hora", "id"));
            default -> throw new DatosInvalidosException("El campo de ordenamiento no está permitido.");
        };
    }
}
