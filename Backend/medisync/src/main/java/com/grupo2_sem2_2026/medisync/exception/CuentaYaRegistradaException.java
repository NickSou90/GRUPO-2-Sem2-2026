package com.grupo2_sem2_2026.medisync.exception;

/**
 * Ya existe una cuenta de acceso para ese paciente (RF-07, CU 2.1,
 * Flujo Alt. 3 — UsuarioService.registrarPaciente).
 */
public class CuentaYaRegistradaException extends UsuarioException {

    public CuentaYaRegistradaException(String message) {
        super(message);
    }
}
