package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.DiaSemana;
import com.grupo2_sem2_2026.medisync.model.EstadoReserva;
import com.grupo2_sem2_2026.medisync.model.EstadoTurno;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;

/**
 * Acceso a datos del TurnoSemanal (tabla turno_semanal).
 * Método a método se completa en la pasada de firmas.
 */
public interface TurnoRepository
        extends JpaRepository<TurnoSemanal, Long>, JpaSpecificationExecutor<TurnoSemanal> {

    /** Turnos de un consultorio, paginados (con el médico, que el listado muestra). */
    @Query(value = "select t from TurnoSemanal t join fetch t.medico where t.consultorio.id = :consultorioId",
            countQuery = "select count(t) from TurnoSemanal t where t.consultorio.id = :consultorioId")
    Page<TurnoSemanal> buscarPorConsultorio(
            @Param("consultorioId") Long consultorioId,
            Pageable pageable
    );

    /** Todos los turnos, paginados (con el médico): el listado general del funcionario. */
    @Query(value = "select t from TurnoSemanal t join fetch t.medico",
            countQuery = "select count(t) from TurnoSemanal t")
    Page<TurnoSemanal> buscarTodos(Pageable pageable);

    /** Todos los turnos en un estado, paginados (con el médico). */
    @Query(value = "select t from TurnoSemanal t join fetch t.medico where t.estadoTurno = :estado",
            countQuery = "select count(t) from TurnoSemanal t where t.estadoTurno = :estado")
    Page<TurnoSemanal> buscarPorEstado(@Param("estado") EstadoTurno estado, Pageable pageable);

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

    @Query("""
            select t
            from TurnoSemanal t
            where t.consultorio.id = :consultorioId
              and t.dia = :dia
              and t.horaInicio < :hasta
              and t.horaFin > :desde
              and t.id <> :turnoId
            """)
    List<TurnoSemanal> buscarSolapadosPorConsultorioExcluyendoTurno(
            @Param("consultorioId") Long consultorioId,
            @Param("dia") DiaSemana dia,
            @Param("desde") LocalTime desde,
            @Param("hasta") LocalTime hasta,
            @Param("turnoId") Long turnoId
    );

    @Query("""
            select t
            from TurnoSemanal t
            where t.medico.id = :medicoId
              and t.dia = :dia
              and t.horaInicio < :hasta
              and t.horaFin > :desde
              and t.id <> :turnoId
            """)
    List<TurnoSemanal> buscarSolapadosPorMedicoExcluyendoTurno(
            @Param("medicoId") Long medicoId,
            @Param("dia") DiaSemana dia,
            @Param("desde") LocalTime desde,
            @Param("hasta") LocalTime hasta,
            @Param("turnoId") Long turnoId
    );

    /**
     * RF-18: turnos del médico, filtrando opcionalmente por cantidad de reservas que no estén
     * en el estado {@code cancelado}. Con {@code fecha}, cuenta solo las de ese día. Los filtros
     * en {@code null} no se aplican: con «(:minimo is null or ...)» en un {@code @Query},
     * Hibernate ata el null como bytea y PostgreSQL falla (spring-data-jpa #3928).
     */
    default Page<TurnoSemanal> buscarPorMedico(
            Long medicoId, Integer minimo, Integer maximo, LocalDate fecha, EstadoReserva cancelado, Pageable pageable
    ) {
        Specification<TurnoSemanal> filtros = FiltrosDeTurno.delMedico(medicoId);
        if (minimo != null) {
            filtros = filtros.and(FiltrosDeTurno.conAlMenosReservas(minimo, fecha, cancelado));
        }
        if (maximo != null) {
            filtros = filtros.and(FiltrosDeTurno.conHastaReservas(maximo, fecha, cancelado));
        }
        return findAll(filtros, pageable);
    }
}
