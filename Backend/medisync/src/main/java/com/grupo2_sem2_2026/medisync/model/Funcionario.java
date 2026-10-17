package com.grupo2_sem2_2026.medisync.model;

import jakarta.persistence.Entity;
import lombok.Getter;
import lombok.Setter;

/**
 * Funcionario del sistema (Modelo de Dominio Final.drawio.xml).
 *
 * <p>Subclase de {@link Usuario} sin atributos propios en el modelo de dominio.
 * Cubre administración (CarteleraService, CatalogoService, TurnoService)
 * según los Casos de Uso.</p>
 */
@Entity
@Getter
@Setter
public class Funcionario extends Usuario {
}
