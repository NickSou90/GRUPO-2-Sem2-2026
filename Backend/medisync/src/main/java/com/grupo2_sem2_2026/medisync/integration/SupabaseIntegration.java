package com.grupo2_sem2_2026.medisync.integration;

import com.grupo2_sem2_2026.medisync.dto.BackupDTO;
import org.springframework.stereotype.Component;

/**
 * Puente con el servicio de backups (Supabase, Documento de Diseño §2.1.5):
 * ejecución diaria programada, listado de copias y purga de antiguas.
 * Implementación pendiente del wiring.
 */
@Component
public class SupabaseIntegration {

    /**
     * Soporte RF-36 — Ejecuta el backup completo de la base de datos
     * (pg_dump / API de Supabase) y devuelve su resultado; invocado por
     * BackupService.ejecutarBackupDiario.
     */
    public BackupDTO ejecutarBackup() {
        throw new UnsupportedOperationException("Sprint 1 — RF-36");
    }
}
