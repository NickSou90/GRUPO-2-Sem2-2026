package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.Consulta;
import org.springframework.data.jpa.domain.Specification;

import java.time.LocalDate;
import java.util.Locale;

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

    static Specification<Consulta> delMedico(Long medicoId) {
        return (consulta, query, cb) ->
                cb.equal(consulta.get("reserva").get("turno").get("medico").get("id"), medicoId);
    }

    static Specification<Consulta> delDia(LocalDate dia) {
        return (consulta, query, cb) -> cb.equal(consulta.get("reserva").<LocalDate>get("fecha"), dia);
    }

    /**
     * El paciente coincide con el texto: su nombre completo lo contiene (sin distinguir
     * mayúsculas) o, si el texto trae dígitos, su cédula los contiene.
     */
    static Specification<Consulta> pacienteCoincide(String texto) {
        String minusculas = texto.trim().toLowerCase(Locale.ROOT);
        String digitos = minusculas.replaceAll("[^0-9]", "");
        return (consulta, query, cb) -> {
            var paciente = consulta.get("reserva").get("paciente");
            var nombreCompleto = cb.lower(cb.concat(
                    cb.concat(cb.coalesce(paciente.<String>get("nombre"), ""), " "),
                    cb.coalesce(paciente.<String>get("apellido"), "")));
            var porNombre = cb.like(nombreCompleto, "%" + escaparLike(minusculas) + "%", '\\');
            if (digitos.isEmpty()) {
                return porNombre;
            }
            return cb.or(porNombre, cb.like(paciente.<String>get("dni"), "%" + digitos + "%"));
        };
    }

    private static String escaparLike(String texto) {
        return texto.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_");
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
