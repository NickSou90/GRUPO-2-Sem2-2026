package com.grupo2_sem2_2026.medisync.model;

import jakarta.persistence.Entity;
import lombok.Getter;
import lombok.Setter;

/**
 * Médico del sistema (Modelo de Dominio Final.drawio.xml).
 *
 * <p>Subclase de {@link Funcionario} sin atributos propios. Se relaciona N:M
 * con {@link Especialidad} (tabla {@code medico_especialidad} del Modelo de Datos).</p>
 *
 * <p>Relación técnica pendiente de mapeo (aquí se decidirá entre ids crudos
 * y referencias a entidad).</p>
 */
@Entity
@Getter
@Setter
public class Medico extends Funcionario {
}
