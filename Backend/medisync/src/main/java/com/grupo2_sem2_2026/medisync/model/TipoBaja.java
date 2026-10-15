package com.grupo2_sem2_2026.medisync.model;

/**
 * Modo de baja de un usuario. Documento de Casos de Uso (baja de usuario):
 * "Detecta que la cuenta fue dada de baja lógicamente (RN-09)" y Documento
 * de Requerimientos RN-09: la baja física exige que no existan reservas,
 * turnos u órdenes asociadas; si existen, la baja es lógica (activo=false).
 */
public enum TipoBaja {
    LOGICA,
    FISICA
}
