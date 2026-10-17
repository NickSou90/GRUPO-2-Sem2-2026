package com.grupo2_sem2_2026.medisync.dto;

/**
 * Datos del alta de un consultorio (RF-28, CU 3.4 —
 * CatalogoService.darAltaConsultorio).
 */
public record AltaConsultorioRequest(int numero, int piso, String ubicacion) {
}
