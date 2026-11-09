package com.grupo2_sem2_2026.medisync.dto;

import org.springframework.web.multipart.MultipartFile;

import java.util.List;

/**
 * Edición de un anuncio de la cartelera (RF-19 — CarteleraService.editarAnuncio).
 *
 * <p>El título y el texto reemplazan a los actuales. Los archivos se editan de a
 * partes: se quitan los de {@code rutasAEliminar} (las {@code ruta} de
 * {@link MedioAnuncioDTO}) y se agregan los de {@code archivosNuevos}; el resto
 * queda como estaba.</p>
 */
public record EditarAnuncioRequest(String titulo, String texto, List<String> rutasAEliminar,
                                   List<MultipartFile> archivosNuevos) {
}
