package com.grupo2_sem2_2026.medisync.exception;

/**
 * La cuenta fue dada de baja previamente (RF-01, CU 1.1, Flujo Alt. C —
 * AuthService.iniciarSesion; RN-09): se deriva a la institución.
 */
public class CuentaDadaDeBajaException extends AuthException {

    public CuentaDadaDeBajaException(String message) {
        super(message);
    }
}
