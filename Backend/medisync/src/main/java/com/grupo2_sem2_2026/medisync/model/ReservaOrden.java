package com.grupo2_sem2_2026.medisync.model;

import jakarta.persistence.Entity;
import lombok.Getter;
import lombok.Setter;

import java.time.LocalDate;
import java.time.LocalTime;

/**
 * Reserva de orden (Modelo de Dominio Final.drawio.xml · tabla reserva_orden).
 *
 * <p>La usa ReservaService (reservarOrden · cancelarReserva · listarReservas ·
 * obtenerReserva · emitirOrden) y el médico para otorgar pases.
 * En tabla reserva_orden las referencias (paciente, turno, funcionario, pase)
 * son FKs: id_paciente, id_turno, id_funcionario, id_pase — quedan para el mapeo.</p>
 */
@Entity
@Getter
@Setter
public class ReservaOrden {

    private Long id;

    private LocalDate fecha;

    private LocalTime hora;

    /** Número de orden dentro del turno. */
    private int numero;

    private EstadoReserva estado;
}
