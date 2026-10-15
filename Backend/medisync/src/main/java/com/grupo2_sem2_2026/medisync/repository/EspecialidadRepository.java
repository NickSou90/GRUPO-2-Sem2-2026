package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.Especialidad;
import org.springframework.data.jpa.repository.JpaRepository;

/**
 * Acceso a datos de la Especialidad (tabla especialidad).
 * Método a método se completa en la pasada de firmas.
 */
public interface EspecialidadRepository extends JpaRepository<Especialidad, Long> {
}
