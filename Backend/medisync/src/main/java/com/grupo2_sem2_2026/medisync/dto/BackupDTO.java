package com.grupo2_sem2_2026.medisync.dto;

import com.grupo2_sem2_2026.medisync.model.EstadoBackup;

import java.time.LocalDateTime;

/**
 * Copia de seguridad del listado de backups: fecha de ejecución,
 * tamaño y estado (RF-36 — BackupService.listarBackups).
 */
public record BackupDTO(Long id, LocalDateTime fechaEjecucion, long tamanoBytes,
                        EstadoBackup estado) {
}
