package com.grupo2_sem2_2026.medisync.model;

/**
 * Estado de disponibilidad de un turno semanal (Modelo de Dominio §2.4/2.5):
 * DISPONIBLE para reservas, o suspendido TEMPORAL o PERMANENTEMENTE
 * (RF-21, respetando las reservas confirmadas — RN-11).
 */
public enum EstadoTurno {
    HABILITADO,
    SUSPENDIDO_TEMPORAL,
    SUSPENDIDO_PERMANENTE
}
