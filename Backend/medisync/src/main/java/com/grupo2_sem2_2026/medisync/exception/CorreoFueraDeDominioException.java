package com.grupo2_sem2_2026.medisync.exception;

/**
 * El correo no pertenece al dominio institucional (RF-27, CU 3.3,
 * Flujo Alt. B / RN-07 — UsuarioService.darAltaUsuario).
 */
public class CorreoFueraDeDominioException extends UsuarioException {

    public CorreoFueraDeDominioException(String message) {
        super(message);
    }
}
