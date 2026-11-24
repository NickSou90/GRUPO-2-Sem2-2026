package com.grupo2_sem2_2026.medisync.dto;

import com.grupo2_sem2_2026.medisync.model.Genero;

/**
 * Datos del perfil del usuario autenticado (RF-05 —
 * UsuarioService.obtenerPerfil / editarPerfil).
 *
 * @param cedula cédula del usuario (solo lectura: no se edita desde el perfil);
 *               la usa, por ejemplo, el ticket de confirmación de la reserva
 */
public record PerfilDTO(String nombre, String apellido, String email,
                        String telefono, String domicilio, Genero genero,
                        Boolean notificacionesEmail, String cedula) {
}
