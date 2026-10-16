package com.grupo2_sem2_2026.medisync.exception;

/**
 * Falla del servicio de autenticación externo durante el alta: no se
 * registra nada localmente (RF-27, CU 3.3, Flujo Alt. D —
 * UsuarioService.darAltaUsuario). Nombre corto de
 * {@code FallaServicioAutenticacionException} (firmas.md) —
 * a confirmar en checkpoint M1.
 */
public class FallaServicioAuthException extends UsuarioException {

    public FallaServicioAuthException(String message) {
        super(message);
    }
}
