package com.grupo2_sem2_2026.medisync.dto;

/**
 * Nueva contraseña junto al enlace de recuperación recibido por correo
 * (RF-04, paso 2 — AuthService.restablecerPassword).
 */
public record ResetPasswordRequest(String tokenRecuperacion, String passwordNueva) {
}
