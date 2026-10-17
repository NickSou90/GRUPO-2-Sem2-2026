package com.grupo2_sem2_2026.medisync.dto;

import java.time.LocalDate;

/**
 * Datos del otorgamiento de un pase (RF-17, CU 5.2 —
 * ReservaService.otorgarPase).
 */
public record OtorgarPaseRequest(String cedulaPaciente, Long especialidadId,
                                 LocalDate fechaVencimiento) {
}
