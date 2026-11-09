package com.grupo2_sem2_2026.medisync.dto;

import java.time.LocalDateTime;
import java.util.List;

/**
 * Anuncio publicado en la cartelera (RF-19, RF-06 — CarteleraService).
 *
 * @param urlsImagenes URLs de todos los archivos (imágenes y videos), en orden de
 *                     carga; se mantiene por compatibilidad con el cliente actual
 * @param medios       los mismos archivos, en el mismo orden, con su ruta y su tipo
 */
public record AnuncioDTO(Long id, String titulo, String texto, List<String> urlsImagenes,
                         LocalDateTime fechaPublicacion, String autorNombre, List<MedioAnuncioDTO> medios) {
}
