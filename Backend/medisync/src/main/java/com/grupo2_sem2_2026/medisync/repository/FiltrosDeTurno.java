package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.EstadoReserva;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import jakarta.persistence.criteria.CriteriaBuilder;
import jakarta.persistence.criteria.CriteriaQuery;
import jakarta.persistence.criteria.Predicate;
import jakarta.persistence.criteria.Root;
import jakarta.persistence.criteria.Subquery;
import org.springframework.data.jpa.domain.Specification;

import java.time.LocalDate;

/**
 * Condiciones del listado de turnos del médico (RF-18). Quien arma la consulta agrega solo
 * las de los filtros indicados, así no lleva condiciones ni parámetros de más.
 */
final class FiltrosDeTurno {

    private FiltrosDeTurno() {
    }

    static Specification<TurnoSemanal> delMedico(Long medicoId) {
        return (turno, consulta, cb) -> cb.equal(turno.get("medico").get("id"), medicoId);
    }

    /**
     * Turnos con al menos {@code minimo} reservas en un estado distinto de {@code excluido};
     * con {@code fecha}, solo cuentan las de ese día.
     */
    static Specification<TurnoSemanal> conAlMenosReservas(int minimo, LocalDate fecha, EstadoReserva excluido) {
        return (turno, consulta, cb) ->
                cb.ge(reservasDelTurno(turno, consulta, cb, fecha, excluido), minimo);
    }

    /**
     * Turnos con a lo sumo {@code maximo} reservas en un estado distinto de {@code excluido};
     * con {@code fecha}, solo cuentan las de ese día.
     */
    static Specification<TurnoSemanal> conHastaReservas(int maximo, LocalDate fecha, EstadoReserva excluido) {
        return (turno, consulta, cb) ->
                cb.le(reservasDelTurno(turno, consulta, cb, fecha, excluido), maximo);
    }

    private static Subquery<Long> reservasDelTurno(
            Root<TurnoSemanal> turno, CriteriaQuery<?> consulta, CriteriaBuilder cb,
            LocalDate fecha, EstadoReserva excluido
    ) {
        Subquery<Long> cantidad = consulta.subquery(Long.class);
        Root<ReservaOrden> reserva = cantidad.from(ReservaOrden.class);
        Predicate delTurno = cb.and(
                cb.equal(reserva.get("turno"), turno),
                cb.notEqual(reserva.get("estado"), excluido)
        );
        return cantidad.select(cb.count(reserva)).where(
                fecha == null ? delTurno : cb.and(delTurno, cb.equal(reserva.get("fecha"), fecha))
        );
    }
}
