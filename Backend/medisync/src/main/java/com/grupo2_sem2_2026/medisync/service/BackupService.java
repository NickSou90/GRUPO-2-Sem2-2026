package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.BackupDTO;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;

import java.util.List;

/**
 * Copias de seguridad (RF-36): backup completo diario de la base de datos
 * con retención de 7 días, vía SupabaseIntegration. Nota: en Render (plan
 * gratuito) el job puede pausarse tras 15 min sin tráfico.
 */
@Service
public class BackupService {

    /** RF-36 — Ejecución diaria del backup completo. */
    @Scheduled(cron = "0 30 2 * * *")
    public void ejecutarBackupDiario() {
        throw new UnsupportedOperationException("Sprint 1 — RF-36");
    }

    /** Soporte — Listado de backups disponibles (fecha, tamaño, estado). */
    public List<BackupDTO> listarBackups() {
        throw new UnsupportedOperationException("Sprint 1 — RF-36 (listado de backups)");
    }

    /** RF-36 — Política de retención: elimina copias con más de 7 días. */
    public void purgarBackupsAntiguos() {
        throw new UnsupportedOperationException("Sprint 1 — RF-36 (retención de 7 días)");
    }
}
