package com.grupo2_sem2_2026.medisync.model;

import jakarta.persistence.Entity;
import lombok.Getter;
import lombok.Setter;

/**
 * Administrador del sistema (Modelo de Dominio Final.drawio.xml).
 *
 * <p>Subclase de {@link Funcionario} sin atributos propios.</p>
 */
@Entity
@Getter
@Setter
public class Administrador extends Funcionario {
}
