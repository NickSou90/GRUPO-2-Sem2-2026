package com.grupo2_sem2_2026.medisync.service;

/**
 * Política de privacidad del paciente (V20). El texto vive en el front
 * ({@code lib/ui/compartidas/privacidad/}); acá solo se identifica la versión vigente, que
 * es la que se guarda como aceptada.
 *
 * <p><b>Al cambiar el texto de la política</b> hay que subir {@link #VERSION_VIGENTE} (y la
 * misma constante del front): los pacientes que aceptaron una versión anterior la vuelven a
 * aceptar en su próximo ingreso.</p>
 */
public final class PoliticaPrivacidad {

    /** Fecha de publicación de la versión vigente (ISO). */
    public static final String VERSION_VIGENTE = "2026-12-04";

    private PoliticaPrivacidad() {
    }
}
