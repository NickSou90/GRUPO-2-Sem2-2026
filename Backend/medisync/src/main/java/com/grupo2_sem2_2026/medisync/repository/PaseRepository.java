package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.Pase;
import org.springframework.data.jpa.repository.JpaRepository;

/**
 * Acceso a datos del Pase (tabla pase).
 * Método a método se completa en la pasada de firmas.
 */
public interface PaseRepository extends JpaRepository<Pase, Long> {
}
