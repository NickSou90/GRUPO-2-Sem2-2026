package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.Especialidad;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;

/**
 * Acceso a datos de la Especialidad (tabla especialidad).
 * Método a método se completa en la pasada de firmas.
 */
public interface EspecialidadRepository extends JpaRepository<Especialidad, Long>, JpaSpecificationExecutor<Especialidad> {

    /**
     * QUERY method day-0 (JPA derive). Consumen: CU 3.1 (P2), CU 4.1 (P3),
     * CU 3.5 (P1) y CU 5.2 (P4) — unicidad de nombre de especialidad (restricción MER).
     */
    boolean existsByNombre(String nombre);
}
