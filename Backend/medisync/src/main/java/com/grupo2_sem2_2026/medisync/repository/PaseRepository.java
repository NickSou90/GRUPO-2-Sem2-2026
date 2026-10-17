package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.Pase;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.LocalDate;
import java.util.Optional;

/**
 * Acceso a datos del Pase (tabla pase).
 * Método a método se completa en la pasada de firmas.
 */
public interface PaseRepository extends JpaRepository<Pase, Long> {

    /**
     * QUERY method day-0 (JPA derive). Consumen: CU 2.2 (P4), CU 4.3 (P1) y
     * CU 5.2 (P4) — pase HABILITADO vigente para (paciente, especialidad, fecha).
     */
    Optional<Pase> buscarPaseHabilitado(Long pacienteId, Long especialidadId, LocalDate fecha);

    /**
     * QUERY method day-0 (JPA derive). Consumen: CU 4.3 (P1) y CU 5.2 (P4) —
     * pase EN_USO para (paciente, especialidad), sin fecha.
     */
    Optional<Pase> buscarPaseEnUso(Long pacienteId, Long especialidadId);
}
