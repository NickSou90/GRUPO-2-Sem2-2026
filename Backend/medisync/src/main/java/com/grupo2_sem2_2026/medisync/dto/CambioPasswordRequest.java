package com.grupo2_sem2_2026.medisync.dto;

/**
 * Contraseñas para el cambio de contraseña del usuario autenticado
 * (RF-03 — AuthService.cambiarPassword).
 */
public record CambioPasswordRequest(String passwordActual, String passwordNueva) {
}
