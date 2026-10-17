package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.Paciente;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.Optional;

/** Acceso al padrón de pacientes para el autorregistro. */
public interface PacienteRepository extends JpaRepository<Paciente, Long> {

    @Query("select p from Paciente p where p.dni = cast(:ci as integer)")
    Optional<Paciente> buscarPorCi(@Param("ci") String ci);
}
