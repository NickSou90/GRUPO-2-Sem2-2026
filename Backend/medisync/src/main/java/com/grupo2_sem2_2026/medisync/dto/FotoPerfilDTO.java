package com.grupo2_sem2_2026.medisync.dto;

/**
 * Foto de perfil del usuario autenticado. {@code url} es una URL firmada de
 * corta duración (el bucket es privado) o {@code null} si no hay foto; se
 * genera en cada consulta y no se guarda.
 */
public record FotoPerfilDTO(String url) {
}
