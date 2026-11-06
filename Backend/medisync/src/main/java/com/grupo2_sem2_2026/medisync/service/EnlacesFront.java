package com.grupo2_sem2_2026.medisync.service;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;

/**
 * Enlaces de un solo uso que el backend manda por correo y que abren una
 * pantalla del front web (FRONT_URL), la cual devuelve el código al backend:
 * recuperación de contraseña (RF-04) y activación de cuenta interna (RF-27).
 */
@Component
public class EnlacesFront {

    private final String frontUrl;

    public EnlacesFront(@Value("${FRONT_URL:http://localhost:3000}") String frontUrl) {
        this.frontUrl = frontUrl.endsWith("/") ? frontUrl.substring(0, frontUrl.length() - 1) : frontUrl;
    }

    /** RF-04 — pantalla del front que llama a POST /api/auth/restablecer-password. */
    public String recuperacion(String token) {
        return frontUrl + "/restablecer-password?token=" + codificar(token);
    }

    /** RF-27 — pantalla del front que llama a POST /api/auth/activar-cuenta. */
    public String activacion(String token) {
        return frontUrl + "/activar-cuenta?token=" + codificar(token);
    }

    private static String codificar(String token) {
        return URLEncoder.encode(token, StandardCharsets.UTF_8);
    }
}
