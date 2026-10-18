package com.grupo2_sem2_2026.medisync.model;

import jakarta.persistence.Entity;
import jakarta.persistence.Column;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.ManyToMany;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.Setter;

import java.util.HashSet;
import java.util.Set;

/**
 * Especialidad médica (Modelo de Dominio Final.drawio.xml · tabla especialidad).
 *
 * <p>Se configura con pase previo ({@code requierePase}), dato que condiciona
 * la reserva de orden (ReservaService.emitirOrden / otorgarPase).</p>
 */
@Entity
@Table(name = "especialidad", schema = "public")
@Getter
@Setter
public class Especialidad {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, columnDefinition = "character varying")
    private String nombre;

    @Column(columnDefinition = "text")
    private String descripcion;

    /** Indica si la reserva de esta especialidad exige pase previo del médico. */
    @Column(nullable = false)
    private boolean requierePase;

    @ManyToMany(mappedBy = "especialidades")
    private Set<Medico> medicos = new HashSet<>();
}
