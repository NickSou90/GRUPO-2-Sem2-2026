package com.grupo2_sem2_2026.medisync.exception;

/**
 * La cuenta existe pero no fue activada aún (RF-01, CU 1.1, Flujo Alt. B —
 * AuthService.iniciarSesion): el usuario debe activarla desde el enlace
 * del correo.
 */
public class CuentaNoActivadaException extends AuthException {

    public CuentaNoActivadaException(String message) {
        super(message);
    }
}
