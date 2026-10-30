package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import org.springframework.data.jpa.domain.Specification;

import java.time.LocalDate;

/**
 * Condiciones del historial de reservas del paciente (RF-10). Quien arma la consulta agrega solo
 * las de los filtros indicados, así no lleva condiciones ni parámetros de más.
 */
final class FiltrosDeReserva {

    private FiltrosDeReserva() {
    }

    static Specification<ReservaOrden> delPaciente(Long pacienteId) {
        return (reserva, consulta, cb) -> cb.equal(reserva.get("paciente").get("id"), pacienteId);
    }

    static Specification<ReservaOrden> deEspecialidad(Long especialidadId) {
        return (reserva, consulta, cb) ->
                cb.equal(reserva.get("turno").get("especialidad").get("id"), especialidadId);
    }

    static Specification<ReservaOrden> desde(LocalDate desde) {
        return (reserva, consulta, cb) ->
                cb.greaterThanOrEqualTo(reserva.<LocalDate>get("fecha"), desde);
    }

    static Specification<ReservaOrden> hasta(LocalDate hasta) {
        return (reserva, consulta, cb) ->
                cb.lessThanOrEqualTo(reserva.<LocalDate>get("fecha"), hasta);
    }
}
