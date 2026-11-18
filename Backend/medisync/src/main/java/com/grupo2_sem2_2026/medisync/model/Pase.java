package com.grupo2_sem2_2026.medisync.model;

import jakarta.persistence.Entity;
import jakarta.persistence.Column;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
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
 * <p>Consulta, paciente y especialidad se relacionan mediante las FKs
 * {@code id_consulta}, {@code id_paciente} e {@code id_especialidad}.</p>
 */
@Entity
@Table(name = "pase", schema = "public")
@Getter
@Setter
public class Pase {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    /** Columna fecha_validez; el contrato DTO conserva el nombre fechaVencimiento. */
    @Column(name = "fecha_validez", nullable = false)
    private LocalDate fechaValidez;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, columnDefinition = "character varying")
    private EstadoPase estado = EstadoPase.HABILITADO;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "id_paciente", nullable = false)
    private Paciente paciente;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "id_especialidad", nullable = false)
    private Especialidad especialidad;

    /** Consulta que lo originó; una consulta puede originar varios pases (V10). */
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "id_consulta", nullable = false)
    private Consulta consulta;
}
