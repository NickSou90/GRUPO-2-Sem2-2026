package com.grupo2_sem2_2026.medisync.model;

import jakarta.persistence.Entity;
import lombok.Getter;
import lombok.Setter;

import java.time.LocalDate;

/**
 * Pase de acceso previo (Modelo de Dominio Final.drawio.xml · tabla pase).
 *
 * <p>El médico lo otorga a un paciente para que reserve una especialidad que
 * exige pase previo (Especialidad.requierePase). Ciclo de vida:
 * HABILITADO → EN_USO → CONSUMIDO (EstadoPase).</p>
 *
 * <p>Referencias (consulta, paciente, especialidad) son FKs en tabla pase
 * (id_consulta, id_paciente, id_especialidad) — mapeo pendiente.</p>
 */
@Entity
@Getter
@Setter
public class Pase {

    private Long id;

    private LocalDate fechaValidez;

    private EstadoPase estado;
}
