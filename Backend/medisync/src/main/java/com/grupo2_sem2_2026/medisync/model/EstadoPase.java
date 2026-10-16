package com.grupo2_sem2_2026.medisync.model;

/**
 * Estado del ciclo de vida de un pase (Modelo de Dominio §2.4/2.5):
 * HABILITADO → EN_USO al reservar (RN-14) → CONSUMIDO al emitir la orden
 * (RN-15, definitivo); VENCIDO cuando se supera la fecha de vigencia
 * (RN-12: la rehabilitación tras suspender un turno lo devuelve a
 * HABILITADO sin retroceder la vigencia original).
 */
public enum EstadoPase {
    HABILITADO,
    EN_USO,
    CONSUMIDO,
    VENCIDO
}
