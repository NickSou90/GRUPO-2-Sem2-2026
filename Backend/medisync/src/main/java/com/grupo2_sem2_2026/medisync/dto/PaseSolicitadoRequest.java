package com.grupo2_sem2_2026.medisync.dto;

/**
 * Un pase que el médico agrega a una consulta (CU 5.1 al registrarla, CU 5.2 después):
 * la especialidad (que debe requerir pase) y cuántos meses vale desde hoy, de 1 a 12 (RN-01).
 */
public record PaseSolicitadoRequest(Long especialidadId, Integer mesesVigencia) {
}
