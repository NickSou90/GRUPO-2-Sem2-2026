package com.grupo2_sem2_2026.medisync.dto;

/**
 * Credenciales del inicio de sesión (RF-01, CU 1.1 — AuthService.iniciarSesion).
 */
public record LoginRequest(String email, String password) {
}
