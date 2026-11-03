package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.Consulta;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

/**
 * Acceso a datos de la Consulta (tabla consulta). También sirve la
 * historia clínica derivada: el Documento de Modelo de Datos §2.2 aclara
 * que la historia clínica de un paciente es el conjunto de sus consultas,
 * no una tabla aparte.
 */
public interface ConsultaRepository extends JpaRepository<Consulta, Long>, JpaSpecificationExecutor<Consulta> {

    /** CU 5.1: la reserva ya tiene su consulta registrada (una por reserva). */
    boolean existsByReservaId(Long reservaId);

    /**
     * CU 5.2: consultas del paciente atendidas por el médico que todavía no
     * originaron un pase (un pase por consulta), la más reciente primero.
     */
    @Query("""
            select c
            from Consulta c
            where c.reserva.paciente.id = :pacienteId
              and c.reserva.turno.medico.id = :medicoId
              and not exists (select 1 from Pase p where p.consulta = c)
            order by c.reserva.fecha desc, c.id desc
            """)
    List<Consulta> buscarSinPaseDelMedico(
            @Param("pacienteId") Long pacienteId,
            @Param("medicoId") Long medicoId,
            Pageable pageable
    );

    /**
     * RF-12: historia clínica del paciente (sus consultas registradas) con la reserva, el turno,
     * el médico y la especialidad en una sola consulta. Los filtros en {@code null} no se
     * aplican; {@code desde} y {@code hasta} incluyen el día de la consulta. El orden lo define
     * el {@link Pageable}.
     */
    default Page<Consulta> buscarHistoriaDelPaciente(
            Long pacienteId, Long especialidadId, LocalDate desde, LocalDate hasta, Pageable pageable
    ) {
        Specification<Consulta> filtros = FiltrosDeHistoriaClinica.delPaciente(pacienteId);
        if (especialidadId != null) {
            filtros = filtros.and(FiltrosDeHistoriaClinica.deEspecialidad(especialidadId));
        }
        if (desde != null) {
            filtros = filtros.and(FiltrosDeHistoriaClinica.desde(desde));
        }
        if (hasta != null) {
            filtros = filtros.and(FiltrosDeHistoriaClinica.hasta(hasta));
        }
        return findAll(filtros, pageable);
    }

    /** Trae de una vez lo que muestra la historia (evita una consulta por consulta médica). */
    @Override
    @EntityGraph(attributePaths = {"reserva", "reserva.turno", "reserva.turno.medico", "reserva.turno.especialidad"})
    Page<Consulta> findAll(Specification<Consulta> spec, Pageable pageable);

    /**
     * RF-13: consulta del paciente con su reserva, turno, médico y especialidad en una
     * sola consulta. Si la consulta es de otro paciente no devuelve nada, igual que si
     * no existiera.
     */
    @Query("""
            select c
            from Consulta c
            join fetch c.reserva r
            join fetch r.turno t
            join fetch t.medico
            join fetch t.especialidad
            where c.id = :consultaId and r.paciente.id = :pacienteId
            """)
    Optional<Consulta> buscarDetalleDelPaciente(
            @Param("consultaId") Long consultaId,
            @Param("pacienteId") Long pacienteId
    );

    /**
     * RF-14: la misma consulta para el médico. No filtra por paciente porque el servicio
     * valida si el médico puede ver la historia de ese paciente.
     */
    @Query("""
            select c
            from Consulta c
            join fetch c.reserva r
            join fetch r.turno t
            join fetch t.medico
            join fetch t.especialidad
            where c.id = :consultaId
            """)
    Optional<Consulta> buscarDetalle(@Param("consultaId") Long consultaId);
}
