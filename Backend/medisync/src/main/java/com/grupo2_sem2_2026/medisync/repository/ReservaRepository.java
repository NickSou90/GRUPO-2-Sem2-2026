package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import jakarta.persistence.LockModeType;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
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
public interface ReservaRepository
        extends JpaRepository<ReservaOrden, Long>, JpaSpecificationExecutor<ReservaOrden> {

    /**
     * CU 4.3: reservas RESERVADO de la fecha para la búsqueda de ventanilla. Los filtros en
     * {@code null} no se aplican: con «(:filtro is null or ...)» en un {@code @Query}, Hibernate
     * ata el null como bytea y PostgreSQL falla en {@code lower(bytea)} (spring-data-jpa #3928).
     * El orden lo define el {@link Pageable}.
     */
    default Page<ReservaOrden> buscarPendientesDeEmision(
            LocalDate fecha, Long identificador, String nombre, String cedula, String medico,
            Pageable pageable
    ) {
        Specification<ReservaOrden> filtros = FiltrosDeReserva.pendientesDeEmisionDel(fecha);
        if (identificador != null) {
            filtros = filtros.and(FiltrosDeReserva.conIdentificador(identificador));
        }
        if (nombre != null) {
            filtros = filtros.and(FiltrosDeReserva.dePacienteLlamado(nombre));
        }
        if (cedula != null) {
            filtros = filtros.and(FiltrosDeReserva.dePacienteConCedula(cedula));
        }
        if (medico != null) {
            filtros = filtros.and(FiltrosDeReserva.conMedicoLlamado(medico));
        }
        return findAll(filtros, pageable);
    }

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select t from TurnoSemanal t where t.id = :turnoId")
    Optional<TurnoSemanal> bloquearTurnoParaReserva(@Param("turnoId") Long turnoId);

    /**
     * CU 5.1 — Reservas a las que el médico puede cargarle la consulta: de sus turnos,
     * con la orden EMITIDA, del día {@code hoy} (la consulta se registra el mismo día) y
     * sin consulta registrada (las mismas condiciones que valida el registro).
     */
    @Query("""
            select r
            from ReservaOrden r
            join fetch r.paciente
            join fetch r.turno t
            join fetch t.especialidad
            join fetch t.consultorio
            where t.medico.id = :medicoId
              and r.estado = com.grupo2_sem2_2026.medisync.model.EstadoReserva.EMITIDO
              and r.fecha = :hoy
              and not exists (select c.id from Consulta c where c.reserva = r)
            order by r.hora, r.numero
            """)
    List<ReservaOrden> buscarEmitidasSinConsultaDelMedico(
            @Param("medicoId") Long medicoId,
            @Param("hoy") LocalDate hoy
    );

    /** CU 5.1: bloquea la reserva para que dos registros simultáneos no dupliquen su consulta. */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select r from ReservaOrden r where r.id = :reservaId")
    Optional<ReservaOrden> bloquearReservaParaConsulta(@Param("reservaId") Long reservaId);

    /**
     * RF-11: reserva del paciente con su turno, médico, especialidad, consultorio y pase
     * en una sola consulta. Si la reserva es de otro paciente no devuelve nada, igual
     * que si no existiera.
     */
    @Query("""
            select r
            from ReservaOrden r
            join fetch r.turno t
            join fetch t.medico
            join fetch t.especialidad
            join fetch t.consultorio
            left join fetch r.pase
            where r.id = :reservaId and r.paciente.id = :pacienteId
            """)
    Optional<ReservaOrden> buscarDetalleDelPaciente(
            @Param("reservaId") Long reservaId,
            @Param("pacienteId") Long pacienteId
    );

    /**
     * RF-10: historial de reservas del paciente (todos los estados) con su turno, médico,
     * especialidad, consultorio y pase en una sola consulta. Los filtros en {@code null} no se
     * aplican; {@code desde} y {@code hasta} incluyen el día indicado. El orden lo define el
     * {@link Pageable}.
     */
    default Page<ReservaOrden> buscarReservasDelPaciente(
            Long pacienteId, Long especialidadId, LocalDate desde, LocalDate hasta, Pageable pageable
    ) {
        Specification<ReservaOrden> filtros = FiltrosDeReserva.delPaciente(pacienteId);
        if (especialidadId != null) {
            filtros = filtros.and(FiltrosDeReserva.deEspecialidad(especialidadId));
        }
        if (desde != null) {
            filtros = filtros.and(FiltrosDeReserva.desde(desde));
        }
        if (hasta != null) {
            filtros = filtros.and(FiltrosDeReserva.hasta(hasta));
        }
        return findAll(filtros, pageable);
    }

    /** Trae de una vez lo que muestra el historial (evita una consulta por reserva). */
    @Override
    @EntityGraph(attributePaths = {"turno", "turno.medico", "turno.especialidad", "turno.consultorio", "pase"})
    Page<ReservaOrden> findAll(Specification<ReservaOrden> spec, Pageable pageable);

    /**
     * RF-09: serializa la cancelación con una emisión o cancelación simultáneas de la misma
     * reserva. Filtra por dueño dentro de la consulta: un paciente que prueba ids ajenos no
     * bloquea filas de otros pacientes y recibe lo mismo que si la reserva no existiera.
     */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select r from ReservaOrden r where r.id = :reservaId and r.paciente.id = :pacienteId")
    Optional<ReservaOrden> bloquearReservaParaCancelacion(
            @Param("reservaId") Long reservaId,
            @Param("pacienteId") Long pacienteId
    );

    /**
     * RF-35: reservas no canceladas de pacientes activos entre dos fechas, sin recordatorio.
     * La hora exacta la filtra el servicio, en la zona horaria de la institución.
     */
    @Query("""
            select r
            from ReservaOrden r
            where r.fecha between :desde and :hasta
              and r.estado <> com.grupo2_sem2_2026.medisync.model.EstadoReserva.CANCELADO
              and r.paciente.activo = true
              and not exists (select 1 from Notificacion n where n.reserva = r)
            order by r.fecha, r.hora, r.id
            """)
    List<ReservaOrden> buscarSinRecordatorio(@Param("desde") LocalDate desde, @Param("hasta") LocalDate hasta);

    /** RF-35: serializa el recordatorio para que dos instancias no lo envíen dos veces. */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select r from ReservaOrden r where r.id = :reservaId")
    Optional<ReservaOrden> bloquearReservaParaRecordatorio(@Param("reservaId") Long reservaId);

    /**
     * RN-06 / RN-15: reservas RESERVADO con fecha hasta hoy (inclusive). El servicio descarta
     * las de hoy cuya hora límite (hora - 15 min) todavía no pasó.
     */
    @Query("""
            select r
            from ReservaOrden r
            where r.estado = com.grupo2_sem2_2026.medisync.model.EstadoReserva.RESERVADO
              and r.fecha <= :hoy
            order by r.fecha, r.hora, r.id
            """)
    List<ReservaOrden> buscarReservadasHasta(@Param("hoy") LocalDate hoy);

    /**
     * RN-15: serializa la expiración con una emisión en ventanilla o con otra ejecución del
     * job sobre la misma reserva.
     */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("""
            select r
            from ReservaOrden r
            join fetch r.turno t
            join fetch t.medico
            join fetch t.especialidad
            join fetch r.paciente
            left join fetch r.pase
            where r.id = :reservaId
            """)
    Optional<ReservaOrden> bloquearReservaParaExpiracion(@Param("reservaId") Long reservaId);

    /** CU 4.3: serializa emisiones simultáneas de la misma orden. */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select r from ReservaOrden r where r.id = :reservaId")
    Optional<ReservaOrden> bloquearReservaParaEmision(@Param("reservaId") Long reservaId);

    /**
     * QUERY method day-0 (JPA derive). Consumen: CU 2.2 (P4) y CU 5.2 (P4) —
     * cupo consumido (RN-04): reservas activas (estado distinto de CANCELADO) del
     * turno en la fecha; el mismo criterio que usa la disponibilidad de horas.
     */
    @Query("""
            select count(r)
            from ReservaOrden r
            where r.turno.id = :turnoId
              and r.fecha = :fecha
              and r.estado <> com.grupo2_sem2_2026.medisync.model.EstadoReserva.CANCELADO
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

    /**
     * Números de orden ocupados por reservas no canceladas del turno en la fecha, de menor a
     * mayor. Los de reservas canceladas quedan libres (V4): el servicio asigna el menor libre.
     */
    @Query("""
            select r.numero
            from ReservaOrden r
            where r.turno.id = :turnoId
              and r.fecha = :fecha
              and r.estado <> com.grupo2_sem2_2026.medisync.model.EstadoReserva.CANCELADO
            order by r.numero
            """)
    List<Integer> numerosEnUso(@Param("turnoId") Long turnoId, @Param("fecha") LocalDate fecha);

    /** Reservas activas (estado distinto de CANCELADO) del turno en una fecha, por hora y número. */
    @Query("""
            select r
            from ReservaOrden r
            where r.turno.id = :turnoId
              and r.fecha = :fecha
              and r.estado <> com.grupo2_sem2_2026.medisync.model.EstadoReserva.CANCELADO
            order by r.hora, r.numero
            """)
    List<ReservaOrden> buscarActivasPorTurnoYFecha(
            @Param("turnoId") Long turnoId,
            @Param("fecha") LocalDate fecha
    );

    /**
     * Reservas activas de varios turnos entre dos fechas (inclusive), en UNA consulta: los
     * listados de turnos las agrupan en memoria por turno y fecha en lugar de consultar una
     * vez por turno.
     */
    @Query("""
            select r
            from ReservaOrden r
            where r.turno.id in :turnoIds
              and r.fecha between :desde and :hasta
              and r.estado <> com.grupo2_sem2_2026.medisync.model.EstadoReserva.CANCELADO
            """)
    List<ReservaOrden> buscarActivasPorTurnosEntreFechas(
            @Param("turnoIds") List<Long> turnoIds,
            @Param("desde") LocalDate desde,
            @Param("hasta") LocalDate hasta
    );

    /** RF-18: reservas activas del turno en todas las fechas. */
    @Query("""
            select count(r)
            from ReservaOrden r
            where r.turno.id = :turnoId
              and r.estado <> com.grupo2_sem2_2026.medisync.model.EstadoReserva.CANCELADO
            """)
    long contarReservasActivasDelTurno(@Param("turnoId") Long turnoId);

    /**
     * RF-18: reservas activas de VARIOS turnos en todas las fechas, en una sola consulta
     * (filas {@code [turnoId, cantidad]}; los turnos sin reservas no aparecen).
     */
    @Query("""
            select r.turno.id, count(r)
            from ReservaOrden r
            where r.turno.id in :turnoIds
              and r.estado <> com.grupo2_sem2_2026.medisync.model.EstadoReserva.CANCELADO
            group by r.turno.id
            """)
    List<Object[]> contarReservasActivasPorTurno(@Param("turnoIds") List<Long> turnoIds);

    /**
     * RF-14: el paciente es de este médico si hizo alguna reserva en uno de sus turnos, de
     * cualquier fecha y emitida o no (las que ve en «Mis turnos» y «Crear Consulta»). Las
     * canceladas no cuentan.
     */
    @Query("""
            select case when count(r) > 0 then true else false end
            from ReservaOrden r
            where r.paciente.id = :pacienteId
              and r.turno.medico.id = :medicoId
              and r.estado <> com.grupo2_sem2_2026.medisync.model.EstadoReserva.CANCELADO
            """)
    boolean pacienteReservoConMedico(
            @Param("medicoId") Long medicoId,
            @Param("pacienteId") Long pacienteId
    );

    /** Reservas no canceladas asociadas al turno. */
    @Query("""
            select r
            from ReservaOrden r
            where r.turno.id = :turnoId
              and r.estado <> com.grupo2_sem2_2026.medisync.model.EstadoReserva.CANCELADO
            """)
    List<ReservaOrden> buscarReservasConfirmadasPorTurno(@Param("turnoId") Long turnoId);

    /**
     * RF-32: cantidad de reservas no canceladas por mes de un año calendario, agrupadas en la
     * base de datos. Devuelve filas {@code [mes (1-12), cantidad]} solo para los meses con
     * reservas; el servicio completa con cero el resto.
     */
    @Query("""
            select extract(month from r.fecha), count(r)
            from ReservaOrden r
            where r.fecha >= :desde
              and r.fecha < :hasta
              and r.estado <> com.grupo2_sem2_2026.medisync.model.EstadoReserva.CANCELADO
            group by extract(month from r.fecha)
            order by extract(month from r.fecha)
            """)
    List<Object[]> contarReservasPorMes(
            @Param("desde") LocalDate desde,
            @Param("hasta") LocalDate hasta
    );

    /**
     * Estadística de cancelaciones: reservas con fecha entre {@code desde} y {@code hasta}
     * (inclusive), en una sola fila {@code [total (todos los estados), canceladas]}.
     */
    @Query("""
            select count(r),
                   coalesce(sum(case when r.estado = com.grupo2_sem2_2026.medisync.model.EstadoReserva.CANCELADO
                                     then 1 else 0 end), 0)
            from ReservaOrden r
            where r.fecha between :desde and :hasta
            """)
    List<Object[]> contarReservasYCanceladas(
            @Param("desde") LocalDate desde,
            @Param("hasta") LocalDate hasta
    );

    /**
     * Estadística de ocupación de cupos: reservas no canceladas por turno con fecha entre
     * {@code desde} y {@code hasta} (inclusive). Filas {@code [turnoId, cantidad]}; los turnos
     * sin reservas no aparecen.
     */
    @Query("""
            select r.turno.id, count(r)
            from ReservaOrden r
            where r.fecha between :desde and :hasta
              and r.estado <> com.grupo2_sem2_2026.medisync.model.EstadoReserva.CANCELADO
            group by r.turno.id
            """)
    List<Object[]> contarActivasPorTurnoEntreFechas(
            @Param("desde") LocalDate desde,
            @Param("hasta") LocalDate hasta
    );
}
