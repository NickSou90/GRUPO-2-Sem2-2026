package com.grupo2_sem2_2026.medisync.model;

import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.Setter;

/**
 * Administrador del sistema (Modelo de Dominio Final.drawio.xml).
 *
 * <p>Subclase de {@link Usuario} sin atributos propios.</p>
 */
@Entity
@Table(name = "administrador", schema = "public")
@Getter
@Setter
public class Administrador extends Usuario {
}
