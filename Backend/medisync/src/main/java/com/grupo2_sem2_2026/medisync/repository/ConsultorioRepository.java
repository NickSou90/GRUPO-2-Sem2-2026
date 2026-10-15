package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.Consultorio;
import org.springframework.data.jpa.repository.JpaRepository;

/**
 * Acceso a datos del Consultorio (tabla consultorio).
 * Método a método se completa en la pasada de firmas.
 */
public interface ConsultorioRepository extends JpaRepository<Consultorio, Long> {
}
