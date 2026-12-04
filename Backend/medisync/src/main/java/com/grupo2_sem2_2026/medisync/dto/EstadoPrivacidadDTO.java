package com.grupo2_sem2_2026.medisync.dto;

import java.time.OffsetDateTime;

/**
 * Situación del paciente autenticado frente a la política de privacidad (V20).
 *
 * @param versionVigente  versión que hay que aceptar
 * @param versionAceptada última versión que aceptó; {@code null} si nunca aceptó
 * @param aceptadaEn      cuándo la aceptó; {@code null} si nunca aceptó
 * @param pendiente       {@code true} si todavía no aceptó la versión vigente
 */
public record EstadoPrivacidadDTO(String versionVigente, String versionAceptada, OffsetDateTime aceptadaEn,
                                  boolean pendiente) {
}
