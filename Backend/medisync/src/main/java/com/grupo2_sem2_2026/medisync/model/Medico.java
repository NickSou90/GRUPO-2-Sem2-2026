package com.grupo2_sem2_2026.medisync.model;

import jakarta.persistence.Entity;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.JoinTable;
import jakarta.persistence.ManyToMany;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.Setter;

import java.util.HashSet;
import java.util.Set;

/**
 * Médico del sistema (Modelo de Dominio Final.drawio.xml).
 *
 * <p>Su relación N:M con {@link Especialidad} se persiste en
 * {@code medico_especialidad}.</p>
 */
@Entity
@Table(name = "medico", schema = "public")
@Getter
@Setter
public class Medico extends Usuario {

    @ManyToMany
    @JoinTable(
            name = "medico_especialidad",
            schema = "public",
            joinColumns = @JoinColumn(name = "id_medico"),
            inverseJoinColumns = @JoinColumn(name = "id_especialidad")
    )
    private Set<Especialidad> especialidades = new HashSet<>();
}
