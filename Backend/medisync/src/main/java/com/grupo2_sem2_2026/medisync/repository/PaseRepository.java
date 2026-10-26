package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.Pase;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDate;
import java.util.Optional;

/**
 * Acceso a datos del Pase (tabla pase).
 * Método a método se completa en la pasada de firmas.
 */
public interface PaseRepository extends JpaRepository<Pase, Long> {

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select p from Pase p where p.id = :paseId")
    Optional<Pase> bloquearPorId(@Param("paseId") Long paseId);

    /**
     * QUERY method day-0 (JPA derive). Consumen: CU 2.2 (P4), CU 4.3 (P1) y
     * CU 5.2 (P4) — pase HABILITADO vigente para (paciente, especialidad, fecha).
     */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("""
            select p from Pase p
            where p.paciente.id = :pacienteId
              and p.especialidad.id = :especialidadId
              and p.estado = com.grupo2_sem2_2026.medisync.model.EstadoPase.HABILITADO
              and p.fechaValidez >= :fecha
            """)
    Optional<Pase> buscarPaseHabilitado(
            @Param("pacienteId") Long pacienteId,
            @Param("especialidadId") Long especialidadId,
            @Param("fecha") LocalDate fecha
    );

    /**
     * QUERY method day-0 (JPA derive). Consumen: CU 4.3 (P1) y CU 5.2 (P4) —
     * pase EN_USO para (paciente, especialidad), sin fecha.
     */
    @Query("""
            select p from Pase p
            where p.paciente.id = :pacienteId
              and p.especialidad.id = :especialidadId
              and p.estado = com.grupo2_sem2_2026.medisync.model.EstadoPase.EN_USO
            """)
    Optional<Pase> buscarPaseEnUso(
            @Param("pacienteId") Long pacienteId,
            @Param("especialidadId") Long especialidadId
    );
}
