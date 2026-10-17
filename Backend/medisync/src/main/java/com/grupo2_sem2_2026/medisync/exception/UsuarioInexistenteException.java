package com.grupo2_sem2_2026.medisync.exception;

/**
 * No existe el usuario referenciado en la operación (RF-34 —
 * UsuarioService.darBajaUsuario).
 */
public class UsuarioInexistenteException extends UsuarioException {

    public UsuarioInexistenteException(String message) {
        super(message);
    }
}
