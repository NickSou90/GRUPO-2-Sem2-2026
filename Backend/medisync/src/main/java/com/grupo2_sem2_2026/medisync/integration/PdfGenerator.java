package com.grupo2_sem2_2026.medisync.integration;

import com.grupo2_sem2_2026.medisync.model.Medico;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import org.springframework.stereotype.Component;

/**
 * Generación del PDF de la orden de consulta on-demand (RF-23, CU 4.3 —
 * ReservaService.emitirOrden): arma el documento que se entrega en
 * ventanilla. Implementación pendiente del wiring.
 */
@Component
public class PdfGenerator {

    /**
     * Soporte RF-23 — CU 4.3 Emitir Orden: genera el PDF de la orden con los
     * datos de la reserva, el turno semanal y los involucrados. Firma simple
     * de día 0 (sin detalles de formato); el nombre del archivo lo arma el
     * service (OrdenDTO ya incluye nombreArchivo).
     */
    public byte[] generarOrdenPdf(ReservaOrden reserva, TurnoSemanal turno, Paciente paciente, Medico medico) {
        throw new UnsupportedOperationException("Sprint 1 — RF-23");
    }
}
