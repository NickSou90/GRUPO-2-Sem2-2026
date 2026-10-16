package com.grupo2_sem2_2026.medisync.dto;

import com.grupo2_sem2_2026.medisync.model.DireccionOrden;

/**
 * Filtros del listado de especialidades por nombre e indicación de pase,
 * con ordenamiento (RF-30, RF-18 — CatalogoService.listarEspecialidades).
 */
public record EspecialidadFiltro(String nombre, Boolean requierePase, DireccionOrden orden) {
}
