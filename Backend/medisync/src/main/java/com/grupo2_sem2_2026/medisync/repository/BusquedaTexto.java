package com.grupo2_sem2_2026.medisync.repository;

import jakarta.persistence.criteria.CriteriaBuilder;
import jakarta.persistence.criteria.Expression;
import jakarta.persistence.criteria.Predicate;

/**
 * Búsqueda de texto parcial sin distinguir mayúsculas ni tildes: "velez" encuentra
 * "Vélez" y "VÉLEZ" encuentra "velez". Usa la función {@code normalizar_busqueda} de
 * la migración V11 (minúsculas + unaccent) en los dos lados de la comparación.
 */
public final class BusquedaTexto {

    /** Función SQL creada en V11__busqueda_sin_tildes.sql. */
    static final String FUNCION_NORMALIZAR = "normalizar_busqueda";

    private BusquedaTexto() {
    }

    private static final char ESCAPE = '\\';

    /**
     * {@code campo} contiene {@code texto} (ya recortado por quien llama), sin mayúsculas ni tildes.
     * {@code %} y {@code _} del texto se buscan literalmente, no como comodines.
     */
    public static Predicate contiene(CriteriaBuilder cb, Expression<String> campo, String texto) {
        Expression<String> patron = cb.concat(
                cb.concat("%", normalizar(cb, cb.literal(escaparComodines(texto)))), "%");
        return cb.like(normalizar(cb, campo), patron, ESCAPE);
    }

    private static String escaparComodines(String texto) {
        return texto.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_");
    }

    private static Expression<String> normalizar(CriteriaBuilder cb, Expression<String> valor) {
        return cb.function(FUNCION_NORMALIZAR, String.class, valor);
    }
}
