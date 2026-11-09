package com.grupo2_sem2_2026.medisync.model;

/** Quién originó un cambio auditado (columna {@code auditoria.tipo_actor}, V5). */
public enum TipoActor {
    /** Usuario autenticado de la aplicación. */
    USUARIO,
    /** Proceso del sistema sin sesión (registro público, activación de cuenta, recordatorios). */
    SISTEMA
}
