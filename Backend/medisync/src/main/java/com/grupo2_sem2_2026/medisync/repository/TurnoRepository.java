package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.DiaSemana;
import com.grupo2_sem2_2026.medisync.model.EstadoReserva;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import org.springframework.data.jpa.repository.JpaRepository;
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

    // Sin «(:minimo is null or ...)»: con un parámetro null Hibernate lo ata
    // como bytea y PostgreSQL falla en «>= bytea» (spring-data-jpa #3928).
    // COALESCE con literales numéricos le da tipo; con null el predicado es
    // siempre verdadero (los count nunca son negativos y el máximo int cabe
    // cualquier count), así que sin filtros no filtra. Con :fecha en null,
    // COALESCE con la columna cuenta las reservas de todas las fechas.
    @Query(
            value = """
                    select t
                    from TurnoSemanal t
                    where t.medico.id = :medicoId
                      and (select count(r) from ReservaOrden r
                           where r.turno.id = t.id and r.estado <> :cancelado
                             and r.fecha = coalesce(:fecha, r.fecha))
                          >= coalesce(:minimo, 0)
                      and (select count(r) from ReservaOrden r
                           where r.turno.id = t.id and r.estado <> :cancelado
                             and r.fecha = coalesce(:fecha, r.fecha))
                          <= coalesce(:maximo, 2147483647)
                    """,
            countQuery = """
                    select count(t)
                    from TurnoSemanal t
                    where t.medico.id = :medicoId
                      and (select count(r) from ReservaOrden r
                           where r.turno.id = t.id and r.estado <> :cancelado
                             and r.fecha = coalesce(:fecha, r.fecha))
                          >= coalesce(:minimo, 0)
                      and (select count(r) from ReservaOrden r
                           where r.turno.id = t.id and r.estado <> :cancelado
                             and r.fecha = coalesce(:fecha, r.fecha))
                          <= coalesce(:maximo, 2147483647)
                    """
    )
    Page<TurnoSemanal> buscarPorMedico(
            @Param("medicoId") Long medicoId,
            @Param("minimo") Integer minimo,
            @Param("maximo") Integer maximo,
            @Param("fecha") LocalDate fecha,
            @Param("cancelado") EstadoReserva cancelado,
            Pageable pageable
    );
}
