package com.grupo2_sem2_2026.medisync.dto;

import jakarta.validation.constraints.NotBlank;

/**
 * Body de POST/DELETE /api/notificaciones/dispositivos: el token FCM del
 * dispositivo que la app móvil registra al iniciar sesión y da de baja al
 * cerrar (RNF-10 · canal push). El paciente NUNCA viene del body: lo resuelve
 * el backend de la sesión (RN-08).
 */
public record TokenFcmRequest(@NotBlank(message = "El token del dispositivo es obligatorio.") String token) {
}
