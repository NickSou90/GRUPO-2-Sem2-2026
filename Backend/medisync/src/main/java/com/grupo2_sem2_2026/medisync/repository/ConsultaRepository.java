package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.Consulta;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

/**
 * Acceso a datos de la Consulta (tabla consulta). También sirve la
 * historia clínica derivada: el Documento de Modelo de Datos §2.2 aclara
 * que la historia clínica de un paciente es el conjunto de sus consultas,
 * no una tabla aparte.
 */
public interface ConsultaRepository extends JpaRepository<Consulta, Long> {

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
}
