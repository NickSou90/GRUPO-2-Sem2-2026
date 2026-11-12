package com.grupo2_sem2_2026.medisync.service;

import javax.imageio.ImageIO;
import java.awt.image.BufferedImage;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.UncheckedIOException;

/** Imágenes mínimas pero reales para las pruebas de fotos de perfil. */
public final class ImagenesDePrueba {

    private ImagenesDePrueba() {
    }

    public static byte[] jpeg() {
        return imagen("jpg");
    }

    public static byte[] png() {
        return imagen("png");
    }

    /** WebP mínimo (RIFF + bloque VP8 de relleno): alcanza para la firma y la estructura que se valida. */
    public static byte[] webp() {
        byte[] cuerpo = new byte[18];
        byte[] webp = new byte[12 + 8 + cuerpo.length];
        escribir(webp, 0, "RIFF");
        int tamanoRiff = webp.length - 8;
        for (int i = 0; i < 4; i++) {
            webp[4 + i] = (byte) (tamanoRiff >> (8 * i));
        }
        escribir(webp, 8, "WEBP");
        escribir(webp, 12, "VP8 ");
        for (int i = 0; i < 4; i++) {
            webp[16 + i] = (byte) (cuerpo.length >> (8 * i));
        }
        return webp;
    }

    private static byte[] imagen(String formato) {
        try (ByteArrayOutputStream salida = new ByteArrayOutputStream()) {
            ImageIO.write(new BufferedImage(8, 8, BufferedImage.TYPE_INT_RGB), formato, salida);
            return salida.toByteArray();
        } catch (IOException e) {
            throw new UncheckedIOException(e);
        }
    }

    private static void escribir(byte[] destino, int desde, String texto) {
        for (int i = 0; i < texto.length(); i++) {
            destino[desde + i] = (byte) texto.charAt(i);
        }
    }
}
