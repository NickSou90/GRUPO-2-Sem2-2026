package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import jakarta.persistence.LockModeType;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

/**
 * Acceso a datos de la ReservaOrden (tabla reserva_orden).
 * Método a método se completa en la pasada de firmas.
 */
public interface ReservaRepository extends JpaRepository<ReservaOrden, Long> {

    @Query("""
            select r
            from ReservaOrden r
            join r.paciente p
            join r.turno t
            join t.medico m
            where r.fecha = :fecha
              and r.estado = com.grupo2_sem2_2026.medisync.model.EstadoReserva.RESERVADO
              and (:identificador is null or r.id = :identificador)
              and (:nombre is null or lower(concat(p.nombre, concat(' ', p.apellido)))
                    like lower(concat('%', :nombre, '%')))
              and (:cedula is null or p.dni like concat('%', :cedula, '%'))
              and (:medico is null or lower(concat(m.nombre, concat(' ', m.apellido)))
                    like lower(concat('%', :medico, '%')))
            """)
    Page<ReservaOrden> buscarPendientesDeEmision(
            @Param("fecha") LocalDate fecha,
            @Param("identificador") Long identificador,
            @Param("nombre") String nombre,
            @Param("cedula") String cedula,
            @Param("medico") String medico,
            Pageable pageable
    );

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select t from TurnoSemanal t where t.id = :turnoId")
    Optional<TurnoSemanal> bloquearTurnoParaReserva(@Param("turnoId") Long turnoId);

    /** CU 5.1: bloquea la reserva para que dos registros simultáneos no dupliquen su consulta. */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select r from ReservaOrden r where r.id = :reservaId")
    Optional<ReservaOrden> bloquearReservaParaConsulta(@Param("reservaId") Long reservaId);

    /** CU 4.3: serializa emisiones simultáneas de la misma orden. */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select r from ReservaOrden r where r.id = :reservaId")
    Optional<ReservaOrden> bloquearReservaParaEmision(@Param("reservaId") Long reservaId);

    /**
     * QUERY method day-0 (JPA derive). Consumen: CU 2.2 (P4) y CU 5.2 (P4) —
     * cupo disponible: reservas activas (estado RESERVADO) del turno en la fecha.
     */
    @Query("""
            select count(r)
            from ReservaOrden r
            where r.turno.id = :turnoId
              and r.fecha = :fecha
              and r.estado = com.grupo2_sem2_2026.medisync.model.EstadoReserva.RESERVADO
            """)
    long contarReservasActivas(
            @Param("turnoId") Long turnoId,
            @Param("fecha") LocalDate fecha
    );

    /** CU 2.2: el paciente ya tiene una reserva no cancelada en ese turno y fecha. */
    @Query("""
            select case when count(r) > 0 then true else false end
            from ReservaOrden r
            where r.paciente.id = :pacienteId
              and r.turno.id = :turnoId
              and r.fecha = :fecha
              and r.estado <> com.grupo2_sem2_2026.medisync.model.EstadoReserva.CANCELADO
            """)
    boolean existeReservaActivaDelPaciente(
            @Param("pacienteId") Long pacienteId,
            @Param("turnoId") Long turnoId,
            @Param("fecha") LocalDate fecha
    );

    @Query("""
            select coalesce(max(r.numero), 0)
            from ReservaOrden r
            where r.turno.id = :turnoId and r.fecha = :fecha
            """)
    int obtenerUltimoNumero(@Param("turnoId") Long turnoId, @Param("fecha") LocalDate fecha);

    /** Reservas no canceladas asociadas al turno. */
    @Query("""
            select r
            from ReservaOrden r
            where r.turno.id = :turnoId
              and r.estado <> com.grupo2_sem2_2026.medisync.model.EstadoReserva.CANCELADO
            """)
    List<ReservaOrden> buscarReservasConfirmadasPorTurno(@Param("turnoId") Long turnoId);
}
