package com.grupo2_sem2_2026.medisync.dto;

/**
 * Contraseña actual del usuario autenticado, para confirmar una operación sensible
 * (activar o desactivar la verificación en dos pasos).
 */
public record PasswordRequest(String password) {
}
