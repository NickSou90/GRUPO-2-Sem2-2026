package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import org.springframework.http.MediaType;
import org.springframework.web.multipart.MultipartFile;

import javax.imageio.ImageIO;
import javax.imageio.ImageReader;
import javax.imageio.stream.ImageInputStream;
import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.util.Iterator;
import java.util.Locale;

/**
 * Valida el archivo de una foto de perfil. El tipo se decide por el contenido real
 * (firma del archivo y estructura básica), no por la extensión ni por el
 * {@code Content-Type} que declara el cliente: este último solo se contrasta con lo
 * detectado, y si no coincide se rechaza (MIME engañoso).
 */
final class ValidacionFotoPerfil {

    /** Mismo límite que el bucket "perfiles" de Supabase (2 MiB); el backend no puede superarlo. */
    static final long TAMANO_MAXIMO = 2L * 1024 * 1024;

    private static final MediaType WEBP = MediaType.parseMediaType("image/webp");

    private ValidacionFotoPerfil() {
    }

    /** Foto aceptada: bytes, tipo real detectado y extensión para el nombre del objeto. */
    record FotoValidada(byte[] contenido, MediaType tipo, String extension) {
    }

    static FotoValidada validar(MultipartFile archivo) {
        if (archivo == null || archivo.isEmpty()) {
            throw new DatosInvalidosException("La foto de perfil es obligatoria y no puede estar vacía.");
        }
        if (archivo.getSize() > TAMANO_MAXIMO) {
            throw new DatosInvalidosException("La foto de perfil puede pesar hasta 2 MB.");
        }
        byte[] contenido;
        try {
            contenido = archivo.getBytes();
        } catch (IOException e) {
            throw new DatosInvalidosException("No se pudo leer la foto de perfil.");
        }
        // el tamaño declarado por el cliente no es de fiar: se controla también el real
        if (contenido.length == 0) {
            throw new DatosInvalidosException("La foto de perfil es obligatoria y no puede estar vacía.");
        }
        if (contenido.length > TAMANO_MAXIMO) {
            throw new DatosInvalidosException("La foto de perfil puede pesar hasta 2 MB.");
        }

        FotoValidada foto;
        if (empiezaCon(contenido, 0, 0xFF, 0xD8, 0xFF) && esImagenLegible(contenido, "jpeg")) {
            foto = new FotoValidada(contenido, MediaType.IMAGE_JPEG, "jpg");
        } else if (empiezaCon(contenido, 0, 0x89, 'P', 'N', 'G', 0x0D, 0x0A, 0x1A, 0x0A)
                && esImagenLegible(contenido, "png")) {
            foto = new FotoValidada(contenido, MediaType.IMAGE_PNG, "png");
        } else if (esWebpValido(contenido)) {
            foto = new FotoValidada(contenido, WEBP, "webp");
        } else {
            throw new DatosInvalidosException("La foto de perfil debe ser una imagen JPG, PNG o WEBP válida.");
        }

        if (!foto.tipo().toString().equals(tipoDeclarado(archivo.getContentType()))) {
            throw new DatosInvalidosException(
                    "El tipo declarado de la foto no coincide con su contenido real.");
        }
        return foto;
    }

    private static String tipoDeclarado(String contentType) {
        if (contentType == null) {
            return "";
        }
        int parametros = contentType.indexOf(';');
        String tipo = parametros < 0 ? contentType : contentType.substring(0, parametros);
        return tipo.trim().toLowerCase(Locale.ROOT);
    }

    /** Lee solo el encabezado (dimensiones), sin decodificar los píxeles. */
    private static boolean esImagenLegible(byte[] contenido, String formato) {
        try (ImageInputStream entrada = ImageIO.createImageInputStream(new ByteArrayInputStream(contenido))) {
            Iterator<ImageReader> lectores = ImageIO.getImageReaders(entrada);
            while (lectores.hasNext()) {
                ImageReader lector = lectores.next();
                try {
                    if (!formato.equalsIgnoreCase(lector.getFormatName())) {
                        continue;
                    }
                    lector.setInput(entrada, true, true);
                    return lector.getWidth(0) > 0 && lector.getHeight(0) > 0;
                } finally {
                    lector.dispose();
                }
            }
            return false;
        } catch (IOException | RuntimeException ilegible) {
            return false;
        }
    }

    /** RIFF....WEBP con tamaño coherente y un primer bloque VP8, VP8L o VP8X. */
    private static boolean esWebpValido(byte[] contenido) {
        if (contenido.length < 20 || !empiezaCon(contenido, 0, 'R', 'I', 'F', 'F')
                || !empiezaCon(contenido, 8, 'W', 'E', 'B', 'P')) {
            return false;
        }
        long tamanoRiff = (contenido[4] & 0xFFL) | (contenido[5] & 0xFFL) << 8
                | (contenido[6] & 0xFFL) << 16 | (contenido[7] & 0xFFL) << 24;
        if (tamanoRiff + 8 > contenido.length || tamanoRiff < 12) {
            return false;
        }
        return empiezaCon(contenido, 12, 'V', 'P', '8', ' ')
                || empiezaCon(contenido, 12, 'V', 'P', '8', 'L')
                || empiezaCon(contenido, 12, 'V', 'P', '8', 'X');
    }

    private static boolean empiezaCon(byte[] contenido, int desde, int... firma) {
        if (contenido.length < desde + firma.length) {
            return false;
        }
        for (int i = 0; i < firma.length; i++) {
            if ((contenido[desde + i] & 0xFF) != firma[i]) {
                return false;
            }
        }
        return true;
    }
}
