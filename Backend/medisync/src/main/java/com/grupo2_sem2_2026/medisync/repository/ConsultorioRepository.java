package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.Consultorio;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;

/**
 * Acceso a datos del Consultorio (tabla consultorio).
 * Método a método se completa en la pasada de firmas.
 */
public interface ConsultorioRepository extends JpaRepository<Consultorio, Long>, JpaSpecificationExecutor<Consultorio> {

    /**
     * QUERY method day-0 (JPA derive). Consumen: CU 3.4 (P2) y CU 4.1 (P3) —
     * unicidad (número, piso) del consultorio (restricción MER).
     */
    boolean existsByNumeroAndPiso(int numero, int piso);
}
