package com.grupo2_sem2_2026.medisync.integration;

import com.grupo2_sem2_2026.medisync.model.Medico;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import com.lowagie.text.Document;
import com.lowagie.text.DocumentException;
import com.lowagie.text.Paragraph;
import com.lowagie.text.pdf.PdfWriter;
import java.io.ByteArrayOutputStream;
import org.springframework.stereotype.Component;

/**
 * Generación del PDF de la orden de consulta on-demand (RF-23, CU 4.3 —
 * ReservaService.emitirOrden): arma el documento que se entrega en
 * ventanilla.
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
        if (reserva == null || turno == null || paciente == null || medico == null
                || turno.getEspecialidad() == null) {
            throw new IllegalArgumentException("Los datos de reserva, turno, paciente, médico y especialidad son obligatorios.");
        }

        try (ByteArrayOutputStream salida = new ByteArrayOutputStream()) {
            Document documento = new Document();
            PdfWriter.getInstance(documento, salida);
            documento.open();
            documento.add(new Paragraph("MediSync - Orden médica"));
            documento.add(new Paragraph("Identificador de orden: " + reserva.getId()));
            documento.add(new Paragraph("Paciente: " + paciente.getNombre() + " " + paciente.getApellido()));
            documento.add(new Paragraph("Cédula: " + paciente.getDni()));
            documento.add(new Paragraph("Médico: " + medico.getNombre() + " " + medico.getApellido()));
            documento.add(new Paragraph("Especialidad: " + turno.getEspecialidad().getNombre()));
            documento.add(new Paragraph("Fecha de consulta: " + reserva.getFecha()));
            documento.add(new Paragraph("Horario: " + turno.getHoraInicio() + " - " + turno.getHoraFin()));
            documento.add(new Paragraph("Número de orden: " + reserva.getNumero()));
            documento.close();
            return salida.toByteArray();
        } catch (DocumentException | java.io.IOException exception) {
            throw new IllegalStateException("No se pudo generar el PDF de la orden médica.", exception);
        }
    }
}
