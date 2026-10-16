package com.grupo2_sem2_2026.medisync.dto;

import com.grupo2_sem2_2026.medisync.model.DireccionOrden;

/**
 * Filtros del listado de consultorios por piso, número e identificador
 * (RF-31 — CatalogoService.listarConsultorios).
 */
public record ConsultorioFiltro(Integer piso, Integer numero, Long consultorioId, DireccionOrden orden) {
}
