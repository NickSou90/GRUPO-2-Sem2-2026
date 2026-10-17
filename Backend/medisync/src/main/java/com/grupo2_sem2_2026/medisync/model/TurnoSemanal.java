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
import lombok.Getter;
import lombok.Setter;

import java.time.LocalDate;
import java.time.LocalTime;

/**
 * Turno de atención semanal (Modelo de Dominio Final.drawio.xml · tabla turno_semanal).
 *
 * <p>Se configura con día/horario, cantidad de cupos y consultorio; puede
 * suspenderse temporal o permanentemente (EstadoTurno/TipoSuspension, CU de
 * suspensión: el sistema calcula la fecha de vigor respetando reservas confirmadas).</p>
 *
 * <p>Médico y especialidad se relacionan mediante {@code id_medico} e
 * {@code id_especialidad}. Consultorio y funcionario de publicación quedan
 * pendientes de mapeo.</p>
 */
@Entity
@Table(name = "turno_semanal")
@Getter
@Setter
public class TurnoSemanal {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    private LocalTime horaInicio;

    private LocalTime horaFin;

    private int cantidadCupos;

    /** Estado de disponibilidad (DISPONIBLE / suspendido temporal o permanente). */
    @Enumerated(EnumType.STRING)
    private EstadoTurno estadoTurno;

    /** Fecha a partir de la cual la suspensión entra en vigor (null si no suspendido). */
    private LocalDate fechaSuspension;

    @Enumerated(EnumType.STRING)
    private DiaSemana dia;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "id_medico", nullable = false)
    private Medico medico;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "id_especialidad", nullable = false)
    private Especialidad especialidad;
}
