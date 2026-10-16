package com.grupo2_sem2_2026.medisync.dto;

/**
 * Especialidad médica devuelta por altas, configuración de pase previo y
 * listados (RF-25, RF-29, RF-30, RF-18 — CatalogoService).
 */
public record EspecialidadDTO(Long id, String nombre, String descripcion, boolean requierePase) {
}
