package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.EsquemaCsv;

import java.util.List;

/**
 * Formatos públicos acordados para las importaciones del CU 3.6.
 */
public final class EsquemasImportacionCsv {

    public static final EsquemaCsv ESPECIALIDADES =
            new EsquemaCsv("especialidad", List.of("nombre", "descripcion", "requierePase"));
    public static final EsquemaCsv PACIENTES =
            new EsquemaCsv("paciente", List.of("cedula", "nombre", "apellido", "email"));
    public static final EsquemaCsv CONSULTORIOS =
            new EsquemaCsv("consultorio", List.of("numero", "piso"));
    public static final EsquemaCsv USUARIOS =
            new EsquemaCsv("usuario", List.of("perfil", "cedula", "nombre", "apellido", "email", "especialidad"));
    public static final List<EsquemaCsv> FORMATOS =
            List.of(ESPECIALIDADES, PACIENTES, CONSULTORIOS, USUARIOS);

    private EsquemasImportacionCsv() {
    }
}
