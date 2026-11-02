package com.grupo2_sem2_2026.medisync.dto;

/**
 * Correo de la cuenta cuya contraseña se quiere recuperar
 * (RF-04, paso 1 — AuthService.solicitarRecuperacionPassword).
 */
public record RecuperarPasswordRequest(String email) {
}
