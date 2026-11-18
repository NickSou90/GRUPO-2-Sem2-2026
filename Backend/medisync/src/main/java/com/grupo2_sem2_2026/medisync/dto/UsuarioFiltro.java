package com.grupo2_sem2_2026.medisync.dto;

import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import com.grupo2_sem2_2026.medisync.model.Genero;
import com.grupo2_sem2_2026.medisync.model.Perfil;

/**
 * Filtros combinables de la búsqueda de usuarios (RF-33 — UsuarioService.listarUsuarios).
 */
public record UsuarioFiltro(String nombre, String cedula, String correo, Genero genero,
                            Perfil perfil, DireccionOrden orden) {
}
