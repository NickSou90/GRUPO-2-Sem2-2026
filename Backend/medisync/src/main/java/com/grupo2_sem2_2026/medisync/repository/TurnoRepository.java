package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.DiaSemana;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.LocalTime;
import java.util.List;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;

/**
 * Acceso a datos del TurnoSemanal (tabla turno_semanal).
 * Método a método se completa en la pasada de firmas.
 */
public interface TurnoRepository extends JpaRepository<TurnoSemanal, Long> {

    /**
     * QUERY method day-0 (JPA derive). Consumen: CU 4.1 (P3) y CU 4.2 (P3) —
     * turnos de un consultorio, paginados.
     */
    Page<TurnoSemanal> buscarPorConsultorio(Long consultorioId, Pageable pageable);

    /**
     * QUERY method day-0 (JPA derive). Consumen: CU 4.1 (P3) — conflictos de
     * agenda por consultorio; intervalo semiabierto [desde, hasta).
     */
    List<TurnoSemanal> buscarSolapadosPorConsultorio(Long consultorioId, DiaSemana dia, LocalTime desde, LocalTime hasta);

    /**
     * QUERY method day-0 (JPA derive). Consumen: CU 4.1 (P3) — conflictos de
     * agenda por médico; intervalo semiabierto [desde, hasta).
     */
    List<TurnoSemanal> buscarSolapadosPorMedico(Long medicoId, DiaSemana dia, LocalTime desde, LocalTime hasta);
}
