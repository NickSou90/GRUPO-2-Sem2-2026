package com.grupo2_sem2_2026.medisync.dto;

import com.grupo2_sem2_2026.medisync.model.Perfil;

/**
 * Sesión iniciada: tokens de Supabase y datos del perfil del usuario
 * (RF-01, CU 1.1 — AuthService.iniciarSesion / sesionAutenticada).
 */
public record SesionDTO(String accessToken, String refreshToken, String usuarioId,
                        String email, String nombreCompleto, Perfil perfil) {
}
