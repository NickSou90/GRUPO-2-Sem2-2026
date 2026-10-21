package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.DiaSemana;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalTime;
import java.util.List;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;

/**
 * Acceso a datos del TurnoSemanal (tabla turno_semanal).
 * Método a método se completa en la pasada de firmas.
 */
public interface TurnoRepository extends JpaRepository<TurnoSemanal, Long> {

    /** Turnos de un consultorio, paginados. */
    @Query("select t from TurnoSemanal t where t.consultorio.id = :consultorioId")
    Page<TurnoSemanal> buscarPorConsultorio(
            @Param("consultorioId") Long consultorioId,
            Pageable pageable
    );

    /** Busca turnos que se solapan dentro del mismo consultorio y día. */
    @Query("""
            select t
            from TurnoSemanal t
            where t.consultorio.id = :consultorioId
              and t.dia = :dia
              and t.horaInicio < :hasta
              and t.horaFin > :desde
            """)
    List<TurnoSemanal> buscarSolapadosPorConsultorio(
            @Param("consultorioId") Long consultorioId,
            @Param("dia") DiaSemana dia,
            @Param("desde") LocalTime desde,
            @Param("hasta") LocalTime hasta
    );

    /** Busca turnos que se solapan en la agenda del médico y día. */
    @Query("""
            select t
            from TurnoSemanal t
            where t.medico.id = :medicoId
              and t.dia = :dia
              and t.horaInicio < :hasta
              and t.horaFin > :desde
            """)
    List<TurnoSemanal> buscarSolapadosPorMedico(
            @Param("medicoId") Long medicoId,
            @Param("dia") DiaSemana dia,
            @Param("desde") LocalTime desde,
            @Param("hasta") LocalTime hasta
    );
}
