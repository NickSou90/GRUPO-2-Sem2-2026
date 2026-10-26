package com.grupo2_sem2_2026.medisync.integration;

import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.Medico;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import com.lowagie.text.pdf.PdfReader;
import com.lowagie.text.pdf.parser.PdfTextExtractor;
import org.junit.jupiter.api.Test;

import java.time.LocalDate;
import java.time.LocalTime;
import static org.junit.jupiter.api.Assertions.assertTrue;

class PdfGeneratorTest {

    private final PdfGenerator pdfGenerator = new PdfGenerator();

    @Test
    void generaPdfConDatosDeLaOrden() throws Exception {
        Especialidad especialidad = new Especialidad();
        especialidad.setNombre("Neurología");

        Medico medico = new Medico();
        medico.setNombre("Médico");
        medico.setApellido("Ejemplo");

        Paciente paciente = new Paciente();
        paciente.setNombre("Ana");
        paciente.setApellido("Pérez");
        paciente.setDni("01234567");

        TurnoSemanal turno = new TurnoSemanal();
        turno.setHoraInicio(LocalTime.of(10, 0));
        turno.setHoraFin(LocalTime.of(10, 30));
        turno.setEspecialidad(especialidad);

        ReservaOrden reserva = new ReservaOrden();
        reserva.setId(25L);
        reserva.setFecha(LocalDate.of(2026, 10, 26));
        reserva.setHora(LocalTime.of(10, 0));
        reserva.setNumero(3);

        byte[] pdf = pdfGenerator.generarOrdenPdf(reserva, turno, paciente, medico);
        PdfReader reader = new PdfReader(pdf);
        String contenido = new PdfTextExtractor(reader).getTextFromPage(1);

        assertTrue(reader.getNumberOfPages() > 0);
        assertTrue(contenido.contains("Identificador de orden: 25"));
        assertTrue(contenido.contains("01234567"));
        assertTrue(contenido.contains("Neurología"));
    }
}
