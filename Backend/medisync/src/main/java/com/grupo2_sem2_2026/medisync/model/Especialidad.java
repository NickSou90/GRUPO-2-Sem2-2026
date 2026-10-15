package com.grupo2_sem2_2026.medisync.model;

import jakarta.persistence.Entity;
import lombok.Getter;
import lombok.Setter;

/**
 * Especialidad médica (Modelo de Dominio Final.drawio.xml · tabla especialidad).
 *
 * <p>Se configura con pase previo ({@code requierePase}), dato que condiciona
 * la reserva de orden (ReservaService.emitirOrden / otorgarPase).</p>
 */
@Entity
@Getter
@Setter
public class Especialidad {

    private Long id;

    private String nombre;

    private String descripcion;

    /** Indica si la reserva de esta especialidad exige pase previo del médico. */
    private boolean requierePase;
}
