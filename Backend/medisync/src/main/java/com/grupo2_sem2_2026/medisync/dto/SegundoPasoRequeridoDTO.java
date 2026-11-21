package com.grupo2_sem2_2026.medisync.dto;

/**
 * Respuesta 202 del login cuando la cuenta tiene verificación en dos pasos: se envió
 * un código al correo y el cliente debe repetir el login incluyéndolo.
 *
 * @param correo correo de destino parcialmente oculto (p. ej. {@code j***@gmail.com})
 */
public record SegundoPasoRequeridoDTO(boolean requiereCodigo, String correo) {
}
