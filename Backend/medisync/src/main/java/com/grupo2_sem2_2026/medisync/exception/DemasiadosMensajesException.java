package com.grupo2_sem2_2026.medisync.exception;

/**
 * Se superó el límite de mensajes del formulario de contacto (por correo o en
 * total). El formulario es público y cada mensaje manda correos reales, así que
 * se limita para que no se use para enviar correo masivo desde el dominio.
 * También se usa para el límite de códigos de verificación en dos pasos por hora.
 */
public class DemasiadosMensajesException extends RuntimeException {
    public DemasiadosMensajesException(String message) {
        super(message);
    }
}
