package com.grupo2_sem2_2026.medisync.dto;

/**
 * Petición pública de activación de cuenta interna (CU 3.3).
 */
public record ActivarCuentaRequest(String tokenActivacion, String passwordNueva) {
}

