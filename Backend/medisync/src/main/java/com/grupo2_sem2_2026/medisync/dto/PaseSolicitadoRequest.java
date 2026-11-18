package com.grupo2_sem2_2026.medisync.dto;

import java.time.LocalDate;

/**
 * Un pase que el médico agrega a una consulta (CU 5.1 al registrarla, CU 5.2 después):
 * la especialidad (que debe requerir pase) y hasta cuándo vale (RN-01).
 */
public record PaseSolicitadoRequest(Long especialidadId, LocalDate fechaVencimiento) {
}
