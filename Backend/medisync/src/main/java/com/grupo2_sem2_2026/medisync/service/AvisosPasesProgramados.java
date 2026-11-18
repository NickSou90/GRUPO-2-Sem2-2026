package com.grupo2_sem2_2026.medisync.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/**
 * Job programado — Avisa a los pacientes cuyos pases vencen en los próximos días (RN-02:
 * sin pase vigente no pueden reservar la especialidad). Mismo patrón que
 * {@link RecordatoriosProgramados}: cada aviso corre en su propia transacción y uno que
 * falle no frena al resto. Es idempotente (cada vencimiento se avisa una vez), así que
 * correr seguido no duplica avisos y tolera que Render pause la tarea un rato.
 *
 * <p>{@code medisync.pases-por-vencer.cron=-} apaga la tarea (por ejemplo, un backend
 * local contra una base compartida).</p>
 */
@Component
public class AvisosPasesProgramados {

    private static final Logger log = LoggerFactory.getLogger(AvisosPasesProgramados.class);

    private final NotificacionService notificacionService;

    public AvisosPasesProgramados(NotificacionService notificacionService) {
        this.notificacionService = notificacionService;
    }

    @Scheduled(cron = "${medisync.pases-por-vencer.cron:0 0 * * * *}", zone = "America/Montevideo")
    public void avisarPasesPorVencer() {
        for (Long paseId : notificacionService.buscarPasesPorVencer()) {
            try {
                notificacionService.notificarPasePorVencer(paseId);
            } catch (RuntimeException exception) {
                log.error("No se pudo avisar el vencimiento del pase {}: {}", paseId, exception.getMessage());
            }
        }
    }
}
