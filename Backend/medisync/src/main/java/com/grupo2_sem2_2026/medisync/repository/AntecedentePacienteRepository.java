package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.AntecedentePaciente;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

/** Enfermedades y alergias de los pacientes (V14 · tabla antecedente_paciente). */
public interface AntecedentePacienteRepository extends JpaRepository<AntecedentePaciente, Long> {

    List<AntecedentePaciente> findByPacienteId(Long pacienteId);
}
