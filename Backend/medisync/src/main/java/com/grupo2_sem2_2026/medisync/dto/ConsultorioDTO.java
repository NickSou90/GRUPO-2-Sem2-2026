package com.grupo2_sem2_2026.medisync.dto;

/**
 * Consultorio devuelto por el alta y el listado
 * (RF-28, RF-31 — CatalogoService).
 */
public record ConsultorioDTO(Long id, int numero, int piso, String ubicacion) {
}
