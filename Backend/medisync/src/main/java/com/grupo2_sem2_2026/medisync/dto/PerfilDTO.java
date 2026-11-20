package com.grupo2_sem2_2026.medisync.dto;

import com.grupo2_sem2_2026.medisync.model.Genero;

/**
 * Datos del perfil del usuario autenticado (RF-05 —
 * UsuarioService.obtenerPerfil / editarPerfil).
 */
public record PerfilDTO(String nombre, String apellido, String email,
                        String telefono, String domicilio, Genero genero,
                        Boolean notificacionesEmail) {
}
