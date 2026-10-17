package com.grupo2_sem2_2026.medisync.exception;

/**
 * Falla del servicio de autenticación externo durante el registro o alta:
 * no se persiste el usuario localmente si falla el proveedor (RF-07, CU 2.1,
 * o RF-27, CU 3.3, Flujo Alt. D — UsuarioService). Nombre corto de
 * {@code FallaServicioAutenticacionException} (firmas.md) —
 * a confirmar en checkpoint M1.
 */
public class FallaServicioAuthException extends UsuarioException {

    public FallaServicioAuthException(String message) {
        super(message);
    }
}
