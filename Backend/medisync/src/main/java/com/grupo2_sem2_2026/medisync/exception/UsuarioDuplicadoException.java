package com.grupo2_sem2_2026.medisync.exception;

/**
 * La cédula o el correo ya pertenecen a un usuario registrado
 * (RF-27, CU 3.3, Flujo Alt. C — UsuarioService.darAltaUsuario).
 */
public class UsuarioDuplicadoException extends UsuarioException {

    public UsuarioDuplicadoException(String message) {
        super(message);
    }
}
