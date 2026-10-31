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
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Set;
import java.util.stream.Collectors;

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

    /** Horas de atención del turno: 1 número cada 30 minutos, grilla [horaInicio, horaFin). */
    public List<LocalTime> getHoras() {
        if (horaInicio == null || horaFin == null || !horaInicio.isBefore(horaFin)) {
            return Collections.emptyList();
        }
        List<LocalTime> horas = new ArrayList<>();
        LocalTime actual = horaInicio;
        while (actual.isBefore(horaFin)) {
            horas.add(actual);
            actual = actual.plusMinutes(30);
        }
        return Collections.unmodifiableList(horas);
    }

    /** getHoras() menos las horas con reserva activa (estado ≠ CANCELADO). */
    public List<LocalTime> getHorasDisponibles(List<ReservaOrden> reservas) {
        List<LocalTime> grilla = getHoras();
        if (reservas == null || reservas.isEmpty()) {
            return grilla;
        }
        Set<LocalTime> ocupadas = reservas.stream()
                .filter(r -> r != null && r.getEstado() != EstadoReserva.CANCELADO && r.getHora() != null)
                .map(ReservaOrden::getHora)
                .collect(Collectors.toSet());
        return grilla.stream()
                .filter(h -> !ocupadas.contains(h))
                .toList();
    }
}
