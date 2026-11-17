package com.grupo2_sem2_2026.medisync.dto;

import java.time.OffsetDateTime;

/**
 * Notificación de la interfaz (campana de la barra; RF-16, RF-17, RF-35 y avisos
 * de cuenta — NotificacionService.listarNotificaciones). {@code titulo} puede ser
 * nulo en notificaciones viejas.
 */
public record NotificacionDTO(
        Long id, String titulo, String mensaje, OffsetDateTime fechaEnvio, boolean leida) {
}
