package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.Pase;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDate;
import java.util.Collection;
import java.util.List;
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

    /**
     * Pases del paciente con su especialidad y el médico que los otorgó (el de
     * la consulta que los originó), para mostrárselos (GET /api/pases).
     */
    @Query("""
            select p from Pase p
            join fetch p.especialidad
            left join fetch p.consulta c
            left join fetch c.reserva r
            left join fetch r.turno t
            left join fetch t.medico
            where p.paciente.id = :pacienteId
            """)
    List<Pase> buscarDelPaciente(@Param("pacienteId") Long pacienteId);

    /** Pases que originó la consulta, con su especialidad, en el orden en que se otorgaron. */
    @Query("""
            select p from Pase p
            join fetch p.especialidad
            where p.consulta.id = :consultaId
            order by p.id
            """)
    List<Pase> buscarDeConsulta(@Param("consultaId") Long consultaId);

    /** Cantidad de pases de cada consulta indicada: filas {@code [idConsulta, cantidad]} (sin pases no aparece). */
    @Query("""
            select p.consulta.id, count(p) from Pase p
            where p.consulta.id in :consultaIds
            group by p.consulta.id
            """)
    List<Object[]> contarPorConsulta(@Param("consultaIds") Collection<Long> consultaIds);

    /** Ids de los pases HABILITADOS que vencen entre {@code desde} y {@code hasta} (aviso de vencimiento). */
    @Query("""
            select p.id from Pase p
            where p.estado = com.grupo2_sem2_2026.medisync.model.EstadoPase.HABILITADO
              and p.fechaValidez between :desde and :hasta
            """)
    List<Long> buscarHabilitadosQueVencenEntre(
            @Param("desde") LocalDate desde,
            @Param("hasta") LocalDate hasta
    );
}
