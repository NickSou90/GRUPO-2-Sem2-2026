package com.grupo2_sem2_2026.medisync.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/**
 * RF-35 (job programado) — Detecta periódicamente las reservas cuya consulta se aproxima
 * (48 hs) y dispara los recordatorios pendientes. Vive fuera de {@link NotificacionService}
 * para que cada recordatorio corra en su propia transacción y uno que falle no frene al resto.
 *
 * <p>{@code medisync.recordatorios.cron=-} apaga la tarea (por ejemplo, un backend local
 * contra una base compartida). Limitación de Render: tareas pausadas tras 15 min sin tráfico.</p>
 */
@Component
public class RecordatoriosProgramados {

    private static final Logger log = LoggerFactory.getLogger(RecordatoriosProgramados.class);

    private final NotificacionService notificacionService;

    public RecordatoriosProgramados(NotificacionService notificacionService) {
        this.notificacionService = notificacionService;
    }

    @Scheduled(cron = "${medisync.recordatorios.cron:0 */15 * * * *}")
    public void procesarRecordatoriosPendientes() {
        for (Long reservaId : notificacionService.buscarReservasParaRecordar()) {
            try {
                notificacionService.notificarRecordatorio(reservaId);
            } catch (RuntimeException exception) {
                log.error("No se pudo enviar el recordatorio de la reserva {}: {}", reservaId, exception.getMessage());
            }
        }
    }
}
