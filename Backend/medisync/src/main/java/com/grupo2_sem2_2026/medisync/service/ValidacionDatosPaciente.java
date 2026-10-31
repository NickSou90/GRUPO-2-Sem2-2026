package com.grupo2_sem2_2026.medisync.service;

import java.util.Optional;
import java.util.regex.Pattern;

/**
 * Reglas de formato de un paciente del padrón (RF-26, CU 3.2 paso 6).
 *
 * <p>Las comparten el alta individual (CatalogoService.darAltaPaciente) y la
 * carga masiva (ProcesadorPacientesCsv), porque el CU 3.2 exige que la carga
 * masiva aplique a cada fila las mismas validaciones. Los largos máximos son
 * los de las columnas de {@code usuario} en V1__init.sql.</p>
 */
final class ValidacionDatosPaciente {

    private static final Pattern CI_PATTERN = Pattern.compile("\\d{7,8}");
    private static final Pattern EMAIL_PATTERN = Pattern.compile("^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$");
    private static final int LARGO_MAXIMO_NOMBRE = 100;
    private static final int LARGO_MAXIMO_EMAIL = 254;

    private ValidacionDatosPaciente() {
    }

    /**
     * Valida los datos ya recortados (sin espacios al inicio ni al final).
     *
     * @return el motivo del primer dato inválido, o vacío si todos son válidos
     */
    static Optional<String> motivoInvalido(String cedula, String nombre, String apellido, String email) {
        if (cedula == null || !CI_PATTERN.matcher(cedula).matches()) {
            return Optional.of("La cédula debe contener 7 u 8 dígitos.");
        }
        if (nombre == null || nombre.isBlank() || apellido == null || apellido.isBlank()) {
            return Optional.of("El nombre y el apellido son obligatorios.");
        }
        if (nombre.length() > LARGO_MAXIMO_NOMBRE || apellido.length() > LARGO_MAXIMO_NOMBRE) {
            return Optional.of("El nombre y el apellido no pueden superar los "
                    + LARGO_MAXIMO_NOMBRE + " caracteres.");
        }
        if (email == null || email.length() > LARGO_MAXIMO_EMAIL || !EMAIL_PATTERN.matcher(email).matches()) {
            return Optional.of("El correo electrónico no es válido.");
        }
        return Optional.empty();
    }
}
