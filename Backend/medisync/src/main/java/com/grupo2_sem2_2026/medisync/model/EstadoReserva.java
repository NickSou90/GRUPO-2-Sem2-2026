package com.grupo2_sem2_2026.medisync.model;

/**
 * Estado del ciclo de vida de una reserva de orden: nace RESERVADA al
 * confirmar la reserva (RF-08), pasa a EMITIDA al emitir la orden en
 * ventanilla (RF-23) y a ATENDIDA al registrar la consulta médica (RF-16);
 * CANCELADA cuando el paciente cancela dentro del plazo (RF-09).
 */
public enum EstadoReserva {
    RESERVADA,
    CANCELADA,
    EMITIDA,
    ATENDIDA
}
