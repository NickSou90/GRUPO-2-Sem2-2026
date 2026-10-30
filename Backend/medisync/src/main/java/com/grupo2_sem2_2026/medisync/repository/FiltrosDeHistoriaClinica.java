package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.Consulta;
import org.springframework.data.jpa.domain.Specification;

import java.time.LocalDate;

/**
 * Condiciones de la historia clínica del paciente (RF-12). Quien arma la consulta agrega solo las
 * de los filtros indicados, así no lleva condiciones ni parámetros de más.
 */
final class FiltrosDeHistoriaClinica {

    private FiltrosDeHistoriaClinica() {
    }

    static Specification<Consulta> delPaciente(Long pacienteId) {
        return (consulta, query, cb) -> cb.equal(consulta.get("reserva").get("paciente").get("id"), pacienteId);
    }

    static Specification<Consulta> deEspecialidad(Long especialidadId) {
        return (consulta, query, cb) ->
                cb.equal(consulta.get("reserva").get("turno").get("especialidad").get("id"), especialidadId);
    }

    static Specification<Consulta> desde(LocalDate desde) {
        return (consulta, query, cb) ->
                cb.greaterThanOrEqualTo(consulta.get("reserva").<LocalDate>get("fecha"), desde);
    }

    static Specification<Consulta> hasta(LocalDate hasta) {
        return (consulta, query, cb) ->
                cb.lessThanOrEqualTo(consulta.get("reserva").<LocalDate>get("fecha"), hasta);
    }
}
