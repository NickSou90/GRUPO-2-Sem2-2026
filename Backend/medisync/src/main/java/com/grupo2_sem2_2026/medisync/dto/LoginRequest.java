package com.grupo2_sem2_2026.medisync.dto;

/**
 * Credenciales del inicio de sesión (RF-01, CU 1.1 — AuthService.iniciarSesion).
 *
 * @param codigo código de verificación en dos pasos recibido por correo; solo se
 *               manda en el segundo llamado, si la cuenta tiene la verificación activa
 */
public record LoginRequest(String email, String password, String codigo) {

    /** Login sin código: primer paso, o cuenta sin verificación en dos pasos. */
    public LoginRequest(String email, String password) {
        this(email, password, null);
    }
}
