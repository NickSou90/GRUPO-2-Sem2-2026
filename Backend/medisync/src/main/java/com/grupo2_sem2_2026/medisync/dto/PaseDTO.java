package com.grupo2_sem2_2026.medisync.dto;

import com.grupo2_sem2_2026.medisync.model.EstadoPase;

import java.time.LocalDate;

/**
 * Pase habilitante devuelto al otorgarlo (RF-17 — ReservaService.otorgarPase).
 */
public record PaseDTO(Long id, Long pacienteId, Long especialidadId,
                      LocalDate fechaVencimiento, EstadoPase estado) {
}
