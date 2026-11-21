package com.grupo2_sem2_2026.medisync.model;

/** Para qué se envió un código de verificación en dos pasos (V13 · codigo_dos_pasos). */
public enum PropositoCodigo {
    /** Segundo paso del inicio de sesión. */
    LOGIN,
    /** Confirmación del correo al activar la verificación desde el perfil. */
    ACTIVACION
}
