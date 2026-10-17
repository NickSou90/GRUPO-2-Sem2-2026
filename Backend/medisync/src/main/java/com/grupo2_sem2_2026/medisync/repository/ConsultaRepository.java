package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.Consulta;
import org.springframework.data.jpa.repository.JpaRepository;

/**
 * Acceso a datos de la Consulta (tabla consulta). También sirve la
 * historia clínica derivada: el Documento de Modelo de Datos §2.2 aclara
 * que la historia clínica de un paciente es el conjunto de sus consultas,
 * no una tabla aparte.
 */
public interface ConsultaRepository extends JpaRepository<Consulta, Long> {
}
