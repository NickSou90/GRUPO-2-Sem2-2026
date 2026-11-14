package com.grupo2_sem2_2026.medisync.dto;

import com.grupo2_sem2_2026.medisync.model.EstadoCuenta;
import com.grupo2_sem2_2026.medisync.model.Genero;
import com.grupo2_sem2_2026.medisync.model.Perfil;

/**
 * Usuario devuelto por altas y búsquedas (RF-27, RF-33 — UsuarioService).
 *
 * <p>{@code urlFotoPerfil} es una URL firmada de corta duración (nula si no tiene foto o no se
 * pudo firmar).</p>
 */
public record UsuarioDTO(Long id, String cedula, String nombre, String apellido, String email,
                         Genero genero, Perfil perfil, EstadoCuenta estado, Long especialidadId,
                         String urlFotoPerfil) {
}
