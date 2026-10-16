package com.grupo2_sem2_2026.medisync.exception;

/**
 * La cédula no corresponde a un paciente del padrón de la institución
 * (RF-07, CU 2.1, Flujo Alt. 2 / RN-10 — UsuarioService.registrarPaciente).
 */
public class PacienteNoEnPadronException extends UsuarioException {

    public PacienteNoEnPadronException(String message) {
        super(message);
    }
}
