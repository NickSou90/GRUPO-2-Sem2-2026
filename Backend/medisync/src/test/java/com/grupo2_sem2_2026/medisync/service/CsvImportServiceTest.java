package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.EsquemaCsv;
import com.grupo2_sem2_2026.medisync.dto.ResultadoFila;
import com.grupo2_sem2_2026.medisync.exception.ArchivoInvalidoException;
import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockMultipartFile;

import java.nio.charset.StandardCharsets;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class CsvImportServiceTest {

    private final CsvImportService csvImportService = new CsvImportService();

    private final EsquemaCsv esquema = new EsquemaCsv(
            "especialidad", List.of("nombre", "descripcion", "requierePase")
    );

    @Test
    void procesaFilasYReportaNumeroDeFilaYMotivoDeRechazo() {
        ProcesadorFilaCsv procesador = mock(ProcesadorFilaCsv.class);
        when(procesador.procesar(2, new String[]{"Cardiología, infantil", "Descripción", "true"}))
                .thenReturn(new ResultadoFila(true, null));
        when(procesador.procesar(3, new String[]{"Repetida", "", "false"}))
                .thenReturn(new ResultadoFila(false, "Ya existe."));
        MockMultipartFile archivo = csv(
                "\uFEFFnombre,descripcion,requierePase\r\n"
                        + "\"Cardiología, infantil\",\"Descripción\",true\r\n"
                        + "Repetida,,false\r\n"
                        + "Fila,con,columnas,extra\r\n"
        );

        var reporte = csvImportService.importar(archivo, esquema, procesador);

        assertEquals(3, reporte.totalFilas());
        assertEquals(1, reporte.filasDadasDeAlta());
        assertEquals(2, reporte.rechazos().size());
        assertEquals(3, reporte.rechazos().getFirst().numeroFila());
        assertEquals("Ya existe.", reporte.rechazos().getFirst().motivo());
        assertEquals(4, reporte.rechazos().get(1).numeroFila());
        verify(procesador).procesar(2, new String[]{"Cardiología, infantil", "Descripción", "true"});
        verify(procesador).procesar(3, new String[]{"Repetida", "", "false"});
        verify(procesador, never()).procesar(4, new String[]{"Fila", "con", "columnas"});
    }

    @Test
    void rechazaArchivoVacioOCabeceraDistintaAntesDeProcesarFilas() {
        ProcesadorFilaCsv procesador = mock(ProcesadorFilaCsv.class);
        MockMultipartFile archivoVacio = new MockMultipartFile(
                "archivo", "datos.csv", "text/csv", new byte[0]
        );
        MockMultipartFile cabeceraIncorrecta = csv("nombre,requierePase,descripcion\nA,true,B\n");

        assertThrows(ArchivoInvalidoException.class,
                () -> csvImportService.importar(archivoVacio, esquema, procesador));
        assertThrows(ArchivoInvalidoException.class,
                () -> csvImportService.importar(cabeceraIncorrecta, esquema, procesador));

        verify(procesador, never()).procesar(org.mockito.ArgumentMatchers.anyInt(),
                org.mockito.ArgumentMatchers.any());
    }

    @Test
    void rechazaComillasMalformadasAntesDeProcesarFilas() {
        ProcesadorFilaCsv procesador = mock(ProcesadorFilaCsv.class);

        assertThrows(ArchivoInvalidoException.class, () -> csvImportService.importar(
                csv("nombre,descripcion,requierePase\n\"sin cierre,descripción,true\n"),
                esquema,
                procesador
        ));

        verify(procesador, never()).procesar(org.mockito.ArgumentMatchers.anyInt(),
                org.mockito.ArgumentMatchers.any());
    }

    @Test
    void devuelveReporteCuandoNingunaFilaEsValida() {
        ProcesadorFilaCsv procesador = mock(ProcesadorFilaCsv.class);
        when(procesador.procesar(2, new String[]{"Sin nombre", "", "valor incorrecto"}))
                .thenReturn(new ResultadoFila(false, "requiresPase debe ser true o false."));

        var reporte = csvImportService.importar(
                csv("nombre,descripcion,requierePase\nSin nombre,,valor incorrecto\n"),
                esquema,
                procesador
        );

        assertEquals(1, reporte.totalFilas());
        assertEquals(0, reporte.filasDadasDeAlta());
        assertEquals(1, reporte.rechazos().size());
        assertEquals(2, reporte.rechazos().getFirst().numeroFila());
    }

    @Test
    void rechazaArchivosSinExtensionCsv() {
        MockMultipartFile archivo = new MockMultipartFile(
                "archivo", "datos.txt", "text/plain",
                "nombre,descripcion,requierePase\n".getBytes(StandardCharsets.UTF_8)
        );

        assertThrows(ArchivoInvalidoException.class,
                () -> csvImportService.importar(archivo, esquema, mock(ProcesadorFilaCsv.class)));
    }

    private MockMultipartFile csv(String contenido) {
        return new MockMultipartFile(
                "archivo", "datos.csv", "text/csv", contenido.getBytes(StandardCharsets.UTF_8)
        );
    }
}
