package com.grupo2_sem2_2026.medisync.dto;

import com.grupo2_sem2_2026.medisync.model.Perfil;

/**
 * Datos del alta de usuarios internos (RF-27, CU 3.3 —
 * UsuarioService.darAltaUsuario); sin contraseña: llega por el
 * enlace de activación de un solo uso.
 */
public record AltaUsuarioRequest(Perfil perfil, String cedula, String nombre, String apellido,
                                 String email, Long especialidadId) {
}
