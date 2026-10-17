package com.grupo2_sem2_2026.medisync.dto;

import com.grupo2_sem2_2026.medisync.model.Genero;

/**
 * Datos editables del perfil personal (RF-05 — UsuarioService.editarPerfil);
 * nunca incluye credenciales.
 */
public record EditarPerfilRequest(String telefono, String domicilio, Genero genero) {
}
