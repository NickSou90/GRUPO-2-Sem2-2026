package com.grupo2_sem2_2026.medisync.model;

/**
 * Estado del ciclo de vida de un pase (Modelo de Dominio §2.4/2.5):
 * HABILITADO → EN_USO → CONSUMIDO.
 */
public enum EstadoPase {
    HABILITADO,
    EN_USO,
    CONSUMIDO
}
