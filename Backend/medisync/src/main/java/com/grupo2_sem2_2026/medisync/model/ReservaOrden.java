package com.grupo2_sem2_2026.medisync.model;

import jakarta.persistence.Entity;
import jakarta.persistence.Column;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.FetchType;
import jakarta.persistence.Id;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.OneToOne;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.Setter;

import java.time.LocalDate;
import java.time.LocalTime;

/**
 * Reserva de orden (Modelo de Dominio Final.drawio.xml · tabla reserva_orden).
 *
 * <p>La usa ReservaService en el ciclo de la reserva. Paciente, turno y pase
 * se vinculan mediante las FK documentadas en el modelo de datos.</p>
 */
@Entity
@Table(name = "reserva_orden", schema = "public")
@Getter
@Setter
public class ReservaOrden {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false)
    private LocalDate fecha;

    @Column(nullable = false)
    private LocalTime hora;

    /** Número de orden dentro del turno. */
    @Column(nullable = false)
    private int numero;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "id_paciente", nullable = false)
    private Paciente paciente;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "id_turno", nullable = false)
    private TurnoSemanal turno;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "id_pase")
    private Pase pase;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "id_funcionario")
    private Funcionario funcionario;

    @Column(nullable = false, columnDefinition = "character varying")
    @Enumerated(EnumType.STRING)
    private EstadoReserva estado = EstadoReserva.RESERVADO;

    @OneToOne(mappedBy = "reserva", fetch = FetchType.LAZY)
    private Consulta consulta;
}
