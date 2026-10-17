package com.grupo2_sem2_2026.medisync.dto;

import java.time.LocalDateTime;
import java.util.List;

/**
 * Anuncio publicado en la cartelera (RF-19, RF-06 — CarteleraService).
 */
public record AnuncioDTO(Long id, String titulo, String texto, List<String> urlsImagenes,
                         LocalDateTime fechaPublicacion, String autorNombre) {
}
