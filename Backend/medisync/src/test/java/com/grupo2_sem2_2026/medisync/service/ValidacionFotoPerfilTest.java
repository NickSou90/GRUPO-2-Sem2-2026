package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockMultipartFile;

import java.nio.charset.StandardCharsets;
import java.util.Arrays;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

/** Validación del contenido real de las fotos de perfil (JPEG, PNG, WEBP; máximo 2 MB). */
class ValidacionFotoPerfilTest {

    private static MockMultipartFile archivo(String nombre, String tipo, byte[] contenido) {
        return new MockMultipartFile("foto", nombre, tipo, contenido);
    }

    @Test
    void aceptaJpegPngYWebpValidos() {
        assertEquals("jpg", ValidacionFotoPerfil.validar(archivo("a.jpg", "image/jpeg", ImagenesDePrueba.jpeg())).extension());
        assertEquals("jpg", ValidacionFotoPerfil.validar(archivo("a.jpeg", "image/jpeg", ImagenesDePrueba.jpeg())).extension());
        assertEquals("png", ValidacionFotoPerfil.validar(archivo("a.png", "image/png", ImagenesDePrueba.png())).extension());
        assertEquals("webp", ValidacionFotoPerfil.validar(archivo("a.webp", "image/webp", ImagenesDePrueba.webp())).extension());
    }

    @Test
    void ignoraLaExtensionYAceptaParametrosEnElContentType() {
        var foto = ValidacionFotoPerfil.validar(archivo("sin-extension", "IMAGE/PNG; charset=binary", ImagenesDePrueba.png()));
        assertEquals("image/png", foto.tipo().toString());
    }

    @Test
    void rechazaArchivoVacio() {
        assertThrows(DatosInvalidosException.class,
                () -> ValidacionFotoPerfil.validar(archivo("a.png", "image/png", new byte[0])));
        assertThrows(DatosInvalidosException.class, () -> ValidacionFotoPerfil.validar(null));
    }

    @Test
    void rechazaMasDe2MB() {
        byte[] grande = Arrays.copyOf(ImagenesDePrueba.png(), (int) ValidacionFotoPerfil.TAMANO_MAXIMO + 1);
        DatosInvalidosException error = assertThrows(DatosInvalidosException.class,
                () -> ValidacionFotoPerfil.validar(archivo("a.png", "image/png", grande)));
        assertEquals("La foto de perfil puede pesar hasta 2 MB.", error.getMessage());
    }

    @Test
    void aceptaExactamente2MB() {
        byte[] justo = Arrays.copyOf(ImagenesDePrueba.png(), (int) ValidacionFotoPerfil.TAMANO_MAXIMO);
        // el relleno tras el IEND no invalida el PNG
        assertEquals("png", ValidacionFotoPerfil.validar(archivo("a.png", "image/png", justo)).extension());
    }

    @Test
    void rechazaContenidoNoReconocido() {
        byte[] texto = "esto no es una imagen".getBytes(StandardCharsets.UTF_8);
        assertThrows(DatosInvalidosException.class,
                () -> ValidacionFotoPerfil.validar(archivo("a.png", "image/png", texto)));
    }

    @Test
    void rechazaFirmasSinEstructuraDeImagen() {
        // solo la firma, sin encabezado de imagen
        byte[] jpegTruncado = {(byte) 0xFF, (byte) 0xD8, (byte) 0xFF, 0x00, 0x01};
        byte[] pngTruncado = {(byte) 0x89, 'P', 'N', 'G', 0x0D, 0x0A, 0x1A, 0x0A, 0x00};
        byte[] webpFalso = "RIFF\u0000\u0000\u0000\u0000WEBPxxxxxxxxxxxx".getBytes(StandardCharsets.ISO_8859_1);
        assertThrows(DatosInvalidosException.class,
                () -> ValidacionFotoPerfil.validar(archivo("a.jpg", "image/jpeg", jpegTruncado)));
        assertThrows(DatosInvalidosException.class,
                () -> ValidacionFotoPerfil.validar(archivo("a.png", "image/png", pngTruncado)));
        assertThrows(DatosInvalidosException.class,
                () -> ValidacionFotoPerfil.validar(archivo("a.webp", "image/webp", webpFalso)));
    }

    @Test
    void rechazaFormatosNoPermitidosAunqueSeanImagenes() {
        byte[] gif = "GIF89a\u0001\u0000\u0001\u0000".getBytes(StandardCharsets.ISO_8859_1);
        byte[] svg = "<svg xmlns=\"http://www.w3.org/2000/svg\"/>".getBytes(StandardCharsets.UTF_8);
        assertThrows(DatosInvalidosException.class,
                () -> ValidacionFotoPerfil.validar(archivo("a.gif", "image/gif", gif)));
        assertThrows(DatosInvalidosException.class,
                () -> ValidacionFotoPerfil.validar(archivo("a.svg", "image/svg+xml", svg)));
    }

    @Test
    void rechazaMimeEngañoso() {
        // PNG real que se declara como JPEG, y un ejecutable declarado como imagen
        assertThrows(DatosInvalidosException.class,
                () -> ValidacionFotoPerfil.validar(archivo("a.jpg", "image/jpeg", ImagenesDePrueba.png())));
        assertThrows(DatosInvalidosException.class,
                () -> ValidacionFotoPerfil.validar(archivo("a.png", "application/octet-stream", ImagenesDePrueba.png())));
        assertThrows(DatosInvalidosException.class,
                () -> ValidacionFotoPerfil.validar(archivo("a.png", null, ImagenesDePrueba.png())));
        assertThrows(DatosInvalidosException.class,
                () -> ValidacionFotoPerfil.validar(archivo("a.png", "image/png", "MZ\u0090\u0000".getBytes(StandardCharsets.ISO_8859_1))));
    }
}
