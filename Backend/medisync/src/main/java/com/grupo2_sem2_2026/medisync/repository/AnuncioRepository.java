package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.Anuncio;
import org.springframework.data.jpa.repository.JpaRepository;

/**
 * Acceso a datos del Anuncio (tabla anuncio) para la cartelera.
 * Método a método se completa en la pasada de firmas.
 */
public interface AnuncioRepository extends JpaRepository<Anuncio, Long> {
}
