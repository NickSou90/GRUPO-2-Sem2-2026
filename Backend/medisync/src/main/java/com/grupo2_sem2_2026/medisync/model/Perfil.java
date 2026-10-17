package com.grupo2_sem2_2026.medisync.model;

/**
 * Perfiles de usuario del sistema (firmas.md, tipos compartidos):
 * controla el acceso por rol en AuthService.validarSesion.
 */
public enum Perfil {
    PACIENTE,
    MEDICO,
    FUNCIONARIO,
    ADMINISTRADOR
}
