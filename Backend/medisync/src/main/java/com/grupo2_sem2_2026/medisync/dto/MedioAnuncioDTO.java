package com.grupo2_sem2_2026.medisync.dto;

/**
 * Imagen o video de un anuncio de la cartelera (RF-06, RF-19 — CarteleraService).
 *
 * @param ruta identificador del archivo dentro del anuncio; es el valor que se
 *             manda en {@code rutasAEliminar} al editar
 * @param url  URL pública para mostrarlo
 * @param tipo {@link TipoMedio#IMAGEN} o {@link TipoMedio#VIDEO}
 */
public record MedioAnuncioDTO(String ruta, String url, TipoMedio tipo) {

    public enum TipoMedio {
        IMAGEN,
        VIDEO
    }
}
