package com.grupo2_sem2_2026.medisync.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/**
 * RN-06 / RN-15 (job programado) — Detecta periódicamente las reservas cuyo plazo de
 * presentación en ventanilla venció sin emitirse y las expira con su sanción. Vive fuera de
 * {@link ReservaService} para que cada expiración corra en su propia transacción y una que
 * falle no frene al resto.
 *
 * <p>{@code medisync.expiracion-reservas.cron=-} apaga la tarea.</p>
 */
@Component
public class ExpiracionReservasProgramada {

    private static final Logger log = LoggerFactory.getLogger(ExpiracionReservasProgramada.class);

    private final ReservaService reservaService;

    public ExpiracionReservasProgramada(ReservaService reservaService) {
        this.reservaService = reservaService;
    }

    @Scheduled(cron = "${medisync.expiracion-reservas.cron:0 */5 * * * *}")
    public void expirarReservasVencidas() {
        for (Long reservaId : reservaService.buscarReservasVencidasSinEmitir()) {
            try {
                reservaService.expirarReservaPorInasistencia(reservaId);
            } catch (RuntimeException exception) {
                log.error("No se pudo expirar la reserva {}: {}", reservaId, exception.getMessage());
            }
        }
    }
}
