package com.grupo2_sem2_2026.medisync.model;

/**
 * Estado de una ejecución de backup (RF-36, BackupService.listarBackups).
 */
public enum EstadoBackup {
    COMPLETADO,
    FALLIDO,
    EN_PROCESO
}
