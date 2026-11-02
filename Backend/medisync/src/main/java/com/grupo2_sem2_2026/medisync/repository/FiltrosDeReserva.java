package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.EstadoReserva;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import jakarta.persistence.criteria.CriteriaBuilder;
import jakarta.persistence.criteria.Expression;
import jakarta.persistence.criteria.Path;
import jakarta.persistence.criteria.Predicate;
import org.springframework.data.jpa.domain.Specification;

import java.time.LocalDate;
import java.util.Locale;

/**
 * Condiciones de las búsquedas de reservas: historial del paciente (RF-10) y pendientes de
 * emisión (CU 4.3). Quien arma la consulta agrega solo las de los filtros indicados, así no
 * lleva condiciones ni parámetros de más.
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

    /** CU 4.3: reservas en estado RESERVADO de la fecha indicada. */
    static Specification<ReservaOrden> pendientesDeEmisionDel(LocalDate fecha) {
        return (reserva, consulta, cb) -> cb.and(
                cb.equal(reserva.get("fecha"), fecha),
                cb.equal(reserva.get("estado"), EstadoReserva.RESERVADO)
        );
    }

    static Specification<ReservaOrden> conIdentificador(Long identificador) {
        return (reserva, consulta, cb) -> cb.equal(reserva.get("id"), identificador);
    }

    /** Parte del nombre completo del paciente, sin distinguir mayúsculas. */
    static Specification<ReservaOrden> dePacienteLlamado(String nombre) {
        return (reserva, consulta, cb) ->
                contiene(cb, nombreCompleto(cb, reserva.get("paciente")), nombre);
    }

    /** Parte de la cédula del paciente. */
    static Specification<ReservaOrden> dePacienteConCedula(String cedula) {
        return (reserva, consulta, cb) ->
                cb.like(reserva.get("paciente").<String>get("dni"), "%" + cedula + "%");
    }

    /** Parte del nombre completo del médico del turno, sin distinguir mayúsculas. */
    static Specification<ReservaOrden> conMedicoLlamado(String medico) {
        return (reserva, consulta, cb) ->
                contiene(cb, nombreCompleto(cb, reserva.get("turno").get("medico")), medico);
    }

    private static Expression<String> nombreCompleto(CriteriaBuilder cb, Path<?> persona) {
        return cb.concat(cb.concat(persona.<String>get("nombre"), " "), persona.<String>get("apellido"));
    }

    private static Predicate contiene(CriteriaBuilder cb, Expression<String> valor, String texto) {
        return cb.like(cb.lower(valor), "%" + texto.toLowerCase(Locale.ROOT) + "%");
    }
}
