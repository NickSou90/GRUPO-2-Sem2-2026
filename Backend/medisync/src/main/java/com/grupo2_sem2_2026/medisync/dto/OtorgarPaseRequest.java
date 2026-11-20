package com.grupo2_sem2_2026.medisync.dto;

/**
 * Datos del otorgamiento de un pase (RF-17, CU 5.2 —
 * ReservaService.otorgarPase).
 *
 * @param mesesVigencia meses de vigencia del pase desde hoy, de 1 a 12 (RN-01)
 */
public record OtorgarPaseRequest(String cedulaPaciente, Long especialidadId,
                                 Integer mesesVigencia) {
}
