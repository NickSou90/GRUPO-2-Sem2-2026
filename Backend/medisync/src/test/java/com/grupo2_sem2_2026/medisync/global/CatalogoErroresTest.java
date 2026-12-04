package com.grupo2_sem2_2026.medisync.global;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.stream.Stream;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;

class CatalogoErroresTest {

    /** Excepciones de programación: nunca llegan al usuario con su mensaje. */
    private static final Set<String> EXCEPCIONES_INTERNAS = Set.of(
        "IllegalStateException", "IllegalArgumentException", "UnsupportedOperationException",
        "RuntimeException", "NullPointerException", "UncheckedIOException");

    private static final Pattern LANZAMIENTO = Pattern.compile(
        "new\\s+(\\w+Exception)\\s*\\(\\s*\"((?:[^\"\\\\]|\\\\.)*)\"\\s*(\\+)?");

    @Test
    void todoMensajeDeExcepcionTieneCodigo() throws IOException {
        List<String> sinCodigo = new ArrayList<>();
        try (Stream<Path> archivos = Files.walk(Path.of("src/main/java"))) {
            for (Path archivo : archivos.filter(ruta -> ruta.toString().endsWith(".java")).toList()) {
                Matcher lanzamiento = LANZAMIENTO.matcher(Files.readString(archivo, StandardCharsets.UTF_8));
                while (lanzamiento.find()) {
                    if (EXCEPCIONES_INTERNAS.contains(lanzamiento.group(1))) {
                        continue;
                    }
                    String texto = lanzamiento.group(2).replace("\\\"", "\"");
                    boolean concatenado = lanzamiento.group(3) != null;
                    boolean tieneCodigo = concatenado
                        ? CatalogoErrores.textos().stream().anyMatch(t -> t.startsWith(texto) || t.contains("}" + texto))
                        : CatalogoErrores.codificar(texto).isPresent();
                    if (!tieneCodigo) {
                        sinCodigo.add(archivo.getFileName() + ": " + texto);
                    }
                }
            }
        }
        assertTrue(sinCodigo.isEmpty(), "Mensajes sin código en CatalogoErrores: " + sinCodigo);
    }

    @Test
    void reconoceUnMensajeFijo() {
        var codificado = CatalogoErrores.codificar("El turno no tiene cupos disponibles para esa fecha.");
        assertEquals("TURNO_SIN_CUPOS", codificado.orElseThrow().codigo());
        assertTrue(codificado.orElseThrow().parametros().isEmpty());
    }

    @Test
    void reconoceUnMensajeConDatosVariables() {
        var codificado = CatalogoErrores.codificar("No existe el anuncio 12.").orElseThrow();
        assertEquals("ANUNCIO_INEXISTENTE", codificado.codigo());
        assertEquals(Map.of("id", "12"), codificado.parametros());
    }

    @Test
    void agregaCodigoYParametrosAlProblema() {
        ProblemDetail problema = ProblemDetail.forStatusAndDetail(HttpStatus.CONFLICT,
            "Ya existe un consultorio con el número 101 en el piso 1");
        CatalogoErrores.agregarCodigo(problema, "consultorio-duplicado");
        assertEquals("CONSULTORIO_DUPLICADO", problema.getProperties().get("codigo"));
        assertEquals(Map.of("numero", "101", "piso", "1"), problema.getProperties().get("parametros"));
    }

    @Test
    void sinEntradaUsaElCodigoDeLaFamilia() {
        ProblemDetail problema = ProblemDetail.forStatusAndDetail(HttpStatus.BAD_REQUEST, "Un mensaje nuevo.");
        CatalogoErrores.agregarCodigo(problema, "datos-invalidos");
        assertEquals("DATOS_INVALIDOS", problema.getProperties().get("codigo"));
        assertFalse(problema.getProperties().containsKey("parametros"));
    }
}
