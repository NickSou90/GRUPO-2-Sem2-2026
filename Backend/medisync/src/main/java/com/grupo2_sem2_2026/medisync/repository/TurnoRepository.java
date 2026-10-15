package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import org.springframework.data.jpa.repository.JpaRepository;

/**
 * Acceso a datos del TurnoSemanal (tabla turno_semanal).
 * Método a método se completa en la pasada de firmas.
 */
public interface TurnoRepository extends JpaRepository<TurnoSemanal, Long> {
}
