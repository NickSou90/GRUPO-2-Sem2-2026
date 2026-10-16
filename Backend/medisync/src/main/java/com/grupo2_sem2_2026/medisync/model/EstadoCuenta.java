package com.grupo2_sem2_2026.medisync.model;

/**
 * Estado de la cuenta de acceso de un usuario (firmas.md, tipos compartidos):
 * pendiente de activación hasta definir la contraseña (RF-27), activa,
 * o dada de baja (RN-09, RF-34).
 */
public enum EstadoCuenta {
    PENDIENTE_ACTIVACION,
    ACTIVA,
    DADA_DE_BAJA
}
