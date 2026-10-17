package com.grupo2_sem2_2026.medisync.dto;

import org.springframework.web.multipart.MultipartFile;

import java.util.List;

/**
 * Datos del anuncio a publicar en la cartelera, con sus imágenes
 * (RF-19 — CarteleraService.publicarAnuncio).
 */
public record PublicarAnuncioRequest(String titulo, String texto, List<MultipartFile> imagenes) {
}
