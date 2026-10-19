package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.EsquemaCsv;
import com.grupo2_sem2_2026.medisync.dto.RechazoDTO;
import com.grupo2_sem2_2026.medisync.dto.ReporteImportacionDTO;
import com.grupo2_sem2_2026.medisync.dto.ResultadoFila;
import com.grupo2_sem2_2026.medisync.exception.ArchivoInvalidoException;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.nio.ByteBuffer;
import java.nio.charset.CharacterCodingException;
import java.nio.charset.CodingErrorAction;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

/**
 * CU 3.6 — Importación Masiva por CSV (caso de uso incluido), genérico para las
 * altas masivas de especialidades, pacientes, usuarios y consultorios (RF-25 a
 * RF-28). No es todo-o-nada: registra las filas válidas y reporta los rechazos;
 * cada servicio de dominio aporta su ProcesadorFilaCsv.
 */
@Service
public class CsvImportService {

    /**
     * Procesa el archivo según el esquema de columnas de la entidad.
     *
     * @throws ArchivoInvalidoException Flujo Alt. A — no es CSV, vacío o
     *                                 encabezado incorrecto (no se procesa ninguna fila)
     */
    public ReporteImportacionDTO importar(MultipartFile archivo, EsquemaCsv esquema,
                                          ProcesadorFilaCsv procesador) throws ArchivoInvalidoException {
        if (archivo == null || archivo.isEmpty()) {
            throw new ArchivoInvalidoException("El archivo CSV es obligatorio y no puede estar vacío.");
        }
        String nombreArchivo = archivo.getOriginalFilename();
        if (nombreArchivo == null || !nombreArchivo.toLowerCase(Locale.ROOT).endsWith(".csv")) {
            throw new ArchivoInvalidoException("El archivo seleccionado debe tener extensión .csv.");
        }
        if (esquema == null || esquema.columnas() == null || esquema.columnas().isEmpty()
                || procesador == null) {
            throw new IllegalArgumentException("El esquema y el procesador CSV son obligatorios.");
        }

        String contenido = leerUtf8(archivo);
        List<List<String>> registros = parsearCsv(contenido);
        if (registros.isEmpty()) {
            throw new ArchivoInvalidoException("El archivo CSV no contiene encabezado.");
        }
        validarEncabezado(registros.getFirst(), esquema);

        int totalFilas = registros.size() - 1;
        int altas = 0;
        List<RechazoDTO> rechazos = new ArrayList<>();
        for (int indice = 1; indice < registros.size(); indice++) {
            int numeroFila = indice + 1;
            List<String> columnas = registros.get(indice);
            if (columnas.size() != esquema.columnas().size()) {
                rechazos.add(new RechazoDTO(numeroFila, "La fila tiene una cantidad de columnas incorrecta."));
                continue;
            }

            String[] valores = columnas.toArray(String[]::new);
            ResultadoFila resultado = procesador.procesar(numeroFila, valores);
            if (resultado == null) {
                throw new IllegalStateException("El procesador CSV devolvió un resultado nulo para la fila "
                        + numeroFila + ".");
            }
            if (resultado.aceptada()) {
                altas++;
            } else {
                String motivo = resultado.motivoRechazo() == null || resultado.motivoRechazo().isBlank()
                        ? "La fila fue rechazada sin indicar un motivo."
                        : resultado.motivoRechazo();
                rechazos.add(new RechazoDTO(numeroFila, motivo));
            }
        }

        return new ReporteImportacionDTO(totalFilas, altas, List.copyOf(rechazos));
    }

    private String leerUtf8(MultipartFile archivo) {
        try {
            return StandardCharsets.UTF_8.newDecoder()
                    .onMalformedInput(CodingErrorAction.REPORT)
                    .onUnmappableCharacter(CodingErrorAction.REPORT)
                    .decode(ByteBuffer.wrap(archivo.getBytes()))
                    .toString();
        } catch (CharacterCodingException exception) {
            throw new ArchivoInvalidoException("El archivo CSV debe estar codificado en UTF-8.");
        } catch (IOException exception) {
            throw new ArchivoInvalidoException("No se pudo leer el archivo CSV.");
        }
    }

    private void validarEncabezado(List<String> encabezado, EsquemaCsv esquema) {
        List<String> columnasLeidas = new ArrayList<>(encabezado);
        if (!columnasLeidas.isEmpty() && columnasLeidas.getFirst().startsWith("\uFEFF")) {
            columnasLeidas.set(0, columnasLeidas.getFirst().substring(1));
        }
        boolean coincide = columnasLeidas.size() == esquema.columnas().size();
        for (int indice = 0; coincide && indice < columnasLeidas.size(); indice++) {
            coincide = columnasLeidas.get(indice).equals(esquema.columnas().get(indice));
        }
        if (!coincide) {
            throw new ArchivoInvalidoException(
                    "El encabezado no coincide con el formato esperado: "
                            + String.join(",", esquema.columnas()) + "."
            );
        }
    }

    private List<List<String>> parsearCsv(String contenido) {
        List<List<String>> registros = new ArrayList<>();
        List<String> registro = new ArrayList<>();
        StringBuilder campo = new StringBuilder();
        boolean entreComillas = false;
        boolean despuesDeComillas = false;
        boolean inicioCampo = true;

        for (int indice = 0; indice < contenido.length(); indice++) {
            char caracter = contenido.charAt(indice);
            if (entreComillas) {
                if (caracter == '"') {
                    if (indice + 1 < contenido.length() && contenido.charAt(indice + 1) == '"') {
                        campo.append('"');
                        indice++;
                    } else {
                        entreComillas = false;
                        despuesDeComillas = true;
                    }
                } else {
                    campo.append(caracter);
                }
                continue;
            }

            if (despuesDeComillas) {
                if (caracter == ',') {
                    agregarCampo(registro, campo);
                    inicioCampo = true;
                    despuesDeComillas = false;
                } else if (caracter == '\n' || caracter == '\r') {
                    agregarCampo(registro, campo);
                    registros.add(List.copyOf(registro));
                    registro.clear();
                    inicioCampo = true;
                    despuesDeComillas = false;
                    if (caracter == '\r' && indice + 1 < contenido.length()
                            && contenido.charAt(indice + 1) == '\n') {
                        indice++;
                    }
                } else if (caracter == ' ' || caracter == '\t') {
                    // Whitespace after a quoted field is ignored.
                } else {
                    throw new ArchivoInvalidoException("El CSV contiene caracteres después de un campo entre comillas.");
                }
                continue;
            }

            if (caracter == '"' && inicioCampo) {
                entreComillas = true;
                inicioCampo = false;
            } else if (caracter == ',') {
                agregarCampo(registro, campo);
                inicioCampo = true;
            } else if (caracter == '\n' || caracter == '\r') {
                agregarCampo(registro, campo);
                registros.add(List.copyOf(registro));
                registro.clear();
                inicioCampo = true;
                if (caracter == '\r' && indice + 1 < contenido.length()
                        && contenido.charAt(indice + 1) == '\n') {
                    indice++;
                }
            } else if (caracter == '"') {
                throw new ArchivoInvalidoException("El CSV contiene comillas fuera de un campo entrecomillado.");
            } else {
                campo.append(caracter);
                inicioCampo = false;
            }
        }

        if (entreComillas) {
            throw new ArchivoInvalidoException("El CSV contiene un campo entrecomillado sin cierre.");
        }
        if (despuesDeComillas || campo.length() > 0 || !registro.isEmpty() || !inicioCampo) {
            agregarCampo(registro, campo);
            registros.add(List.copyOf(registro));
        } else if (contenido.endsWith(",")) {
            agregarCampo(registro, campo);
            registros.add(List.copyOf(registro));
        }
        return registros;
    }

    private void agregarCampo(List<String> registro, StringBuilder campo) {
        registro.add(campo.toString());
        campo.setLength(0);
    }
}
