package com.grupo2_sem2_2026.medisync.dto;

/**
 * Datos del alta de una especialidad médica (RF-25, CU 3.1 —
 * CatalogoService.darAltaEspecialidad).
 */
public record AltaEspecialidadRequest(String nombre, String descripcion, boolean requierePase) {
}
