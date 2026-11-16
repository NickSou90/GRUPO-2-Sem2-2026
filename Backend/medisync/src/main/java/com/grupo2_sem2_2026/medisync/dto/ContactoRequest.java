package com.grupo2_sem2_2026.medisync.dto;

/**
 * Mensaje del formulario público «Contacto»: quién escribe, a qué correo se le
 * responde y el texto de la consulta. Lo valida {@code ContactoService}.
 */
public record ContactoRequest(String nombre, String email, String mensaje) {
}
