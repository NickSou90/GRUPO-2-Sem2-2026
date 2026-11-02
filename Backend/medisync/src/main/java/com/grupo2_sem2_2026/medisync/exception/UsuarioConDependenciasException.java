package com.grupo2_sem2_2026.medisync.exception;

/**
 * No se puede eliminar al usuario porque tiene datos operativos de terceros asociados
 * (turnos con reservas, órdenes emitidas, etc.; RF-34 — UsuarioService.darBajaUsuario).
 */
public class UsuarioConDependenciasException extends UsuarioException {

    public UsuarioConDependenciasException(String message) {
        super(message);
    }
}
