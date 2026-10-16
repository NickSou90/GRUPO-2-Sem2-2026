package com.grupo2_sem2_2026.medisync.exception;

/**
 * Un perfil interno intenta iniciar sesión desde un canal no permitido
 * (RF-01, CU 1.1, Flujo Alt. D — AuthService.iniciarSesion).
 */
public class CanalNoPermitidoException extends AuthException {

    public CanalNoPermitidoException(String message) {
        super(message);
    }
}
