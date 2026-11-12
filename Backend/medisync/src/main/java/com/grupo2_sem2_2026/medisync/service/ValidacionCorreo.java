package com.grupo2_sem2_2026.medisync.service;

import java.util.List;
import java.util.Locale;
import java.util.regex.Pattern;

/**
 * Validación del correo electrónico, compartida por las altas, el registro y la
 * recuperación de contraseña (CU 2.1 paso 3, CU 3.2 paso 6, CU 3.3 paso 6 y RF-04).
 *
 * <p>Además del formato, rechaza los dominios reservados para documentación y
 * pruebas (RFC 2606 y RFC 6761): no pueden recibir correo, así que todo lo que el
 * sistema les mande por Resend rebota y daña la reputación del dominio remitente.
 * Para datos de prueba usar un alias real (micorreo+algo@gmail.com) o las
 * direcciones de prueba de Resend (delivered+algo@resend.dev).</p>
 */
final class ValidacionCorreo {

    private static final Pattern FORMATO = Pattern.compile("^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$");

    /** Dominios de segundo nivel reservados para ejemplos (RFC 2606 §3). */
    private static final List<String> DOMINIOS_RESERVADOS = List.of("example.com", "example.net", "example.org");

    /** Dominios de primer nivel reservados (RFC 2606 §2 y RFC 6761). */
    private static final List<String> TLD_RESERVADOS = List.of("example", "test", "invalid", "localhost");

    private ValidacionCorreo() {
    }

    /** @return true si el correo tiene formato válido y su dominio puede recibir correo */
    static boolean esValido(String email) {
        if (email == null || !FORMATO.matcher(email).matches()) {
            return false;
        }
        String dominio = email.substring(email.lastIndexOf('@') + 1).toLowerCase(Locale.ROOT);
        String tld = dominio.substring(dominio.lastIndexOf('.') + 1);
        boolean reservado = TLD_RESERVADOS.contains(tld)
                || DOMINIOS_RESERVADOS.stream()
                        .anyMatch(ejemplo -> dominio.equals(ejemplo) || dominio.endsWith("." + ejemplo));
        return !reservado;
    }
}
