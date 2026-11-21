package com.grupo2_sem2_2026.medisync.exception;

/**
 * Inicio de sesión con la contraseña correcta de una cuenta con verificación en dos
 * pasos: falta el código que se acaba de enviar por correo. No es un error: el
 * controller la responde como 202 Accepted ({@code requiereCodigo: true}) y el
 * cliente repite el login con el código.
 */
public class SegundoPasoRequeridoException extends RuntimeException {

    private final String correoEnmascarado;

    public SegundoPasoRequeridoException(String correoEnmascarado) {
        super("Falta el código de verificación enviado por correo.");
        this.correoEnmascarado = correoEnmascarado;
    }

    /** Correo al que se envió el código, parcialmente oculto (p. ej. {@code j***@gmail.com}). */
    public String getCorreoEnmascarado() {
        return correoEnmascarado;
    }
}
