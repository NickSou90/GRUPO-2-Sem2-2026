package com.grupo2_sem2_2026.medisync.model;

import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import jakarta.persistence.Column;
import lombok.Getter;
import lombok.Setter;

import java.time.LocalDate;
import java.time.LocalTime;

/**
 * Turno de atención semanal (Modelo de Dominio Final.drawio.xml · tabla turno_semanal).
 *
 * <p>Se configura con día/horario, cantidad de cupos y consultorio; puede
 * suspenderse temporal o permanentemente.</p>
 */
@Entity
@Table(name = "turno_semanal", schema = "public")
@Getter
@Setter
public class TurnoSemanal {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "hora_inicio", nullable = false)
    private LocalTime horaInicio;

    @Column(name = "hora_fin", nullable = false)
    private LocalTime horaFin;

    @Column(name = "cantidad_cupos", nullable = false)
    private int cantidadCupos;

    @Column(name = "estado", nullable = false, columnDefinition = "character varying")
    @Enumerated(EnumType.STRING)
    private EstadoTurno estadoTurno = EstadoTurno.HABILITADO;

    /** Fecha a partir de la cual la suspensión entra en vigor (null si no suspendido). */
    @Column(name = "fecha_suspension")
    private LocalDate fechaSuspension;

    @Column(nullable = false, columnDefinition = "character varying")
    @Enumerated(EnumType.STRING)
    private DiaSemana dia;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "id_medico", nullable = false)
    private Medico medico;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "id_especialidad", nullable = false)
    private Especialidad especialidad;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "id_consultorio", nullable = false)
    private Consultorio consultorio;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "id_funcionario", nullable = false)
    private Funcionario funcionario;
}
