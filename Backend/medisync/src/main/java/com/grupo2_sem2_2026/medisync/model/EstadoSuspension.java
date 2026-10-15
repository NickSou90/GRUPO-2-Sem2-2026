package com.grupo2_sem2_2026.medisync.model;

/**
 * Estado de disponibilidad de un turno semanal (Modelo de Dominio §2.4/2.5).
 * La suspensión (temporal o permanente) queda plasmada aquí.
 */
public enum EstadoSuspension {
    HABILITADO,
    SUSPENDIDO_TEMPORALMENTE,
    SUSPENDIDO_PERMANENTE
}
