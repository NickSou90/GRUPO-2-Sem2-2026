package com.grupo2_sem2_2026.medisync.dto;

import java.time.OffsetDateTime;

/**
 * Notificación de la interfaz del paciente (RF-16, RF-17, RF-35 —
 * NotificacionService.listarNotificaciones).
 */
public record NotificacionDTO(Long id, String mensaje, OffsetDateTime fechaEnvio) {
}
