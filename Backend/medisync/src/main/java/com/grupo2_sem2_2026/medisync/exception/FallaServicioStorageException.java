package com.grupo2_sem2_2026.medisync.exception;

/**
 * Supabase Storage no respondió o rechazó la operación sobre las imágenes de
 * la cartelera (RF-19 — SupabaseStorageIntegration).
 */
public class FallaServicioStorageException extends RuntimeException {

    public FallaServicioStorageException(String message) {
        super(message);
    }
}
