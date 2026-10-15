package com.grupo2_sem2_2026.medisync.model;

import jakarta.persistence.Entity;
import lombok.Getter;
import lombok.Setter;

import java.time.LocalDate;
import java.time.LocalTime;

/**
 * Turno de atención semanal (Modelo de Dominio Final.drawio.xml · tabla turno_semanal).
 *
 * <p>Se configura con día/horario, cantidad de cupos y consultorio; puede
 * suspenderse temporal o permanentemente (EstadoSuspension/TipoSuspension, CU de
 * suspensión: el sistema calcula la fecha de vigor respetando reservas confirmadas).</p>
 *
 * <p>Relaciones (medico, especialidad, consultorio, funcionario que publica) quedan
 * para el mapeo JPA — en tabla turno_semanal se representan como FKs
 * (id_medico, id_especialidad, id_consultorio, id_funcionario).</p>
 */
@Entity
@Getter
@Setter
public class TurnoSemanal {

    private Long id;

    private LocalTime horaInicio;

    private LocalTime horaFin;

    private int cantidadCupos;

    /** Estado de disponibilidad compacto (HABILITADO / suspendido T o P). */
    private EstadoSuspension estadoTurno;

    /** Fecha a partir de la cual la suspensión entra en vigor (null si no suspendido). */
    private LocalDate fechaSuspension;

    private DiaSemana dia;
}
