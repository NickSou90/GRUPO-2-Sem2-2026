package com.grupo2_sem2_2026.medisync.model;

/**
 * Estado del ciclo de vida de una reserva de orden: nace RESERVADO al
 * confirmar la reserva (RF-08), pasa a EMITIDO al emitir la orden en
 * ventanilla (RF-23) y a CANCELADO cuando se cancela (RF-09). No hay un estado de
 * "atendida": que la consulta se realizó lo indica la consulta registrada
 * para la reserva (RF-15 se cumple al registrarla, RF-16).
 */
public enum EstadoReserva {
    RESERVADO,
    CANCELADO,
    EMITIDO
}
