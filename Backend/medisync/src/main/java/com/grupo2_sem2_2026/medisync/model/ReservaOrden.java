package com.grupo2_sem2_2026.medisync.model;

import jakarta.persistence.Entity;
import jakarta.persistence.Column;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Index;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;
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
@Table(
        name = "reserva_orden",
        uniqueConstraints = {
                @UniqueConstraint(
                        name = "uk_reserva_turno_fecha_numero",
                        columnNames = {"id_turno", "fecha", "numero"}
                ),
                @UniqueConstraint(
                        name = "uk_reserva_identificador_orden",
                        columnNames = "identificador_orden"
                )
        },
        indexes = @Index(name = "idx_reserva_paciente", columnList = "id_paciente")
)
@Getter
@Setter
public class ReservaOrden {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    private LocalDate fecha;

    private LocalTime hora;

    /** Número de orden dentro del turno. */
    private int numero;

    @Column(name = "identificador_orden", nullable = false)
    private String identificadorOrden;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "id_paciente", nullable = false)
    private Paciente paciente;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "id_turno", nullable = false)
    private TurnoSemanal turno;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "id_pase")
    private Pase pase;

    @Enumerated(EnumType.STRING)
    private EstadoReserva estado;
}
