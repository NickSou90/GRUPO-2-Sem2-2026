package com.grupo2_sem2_2026.medisync.dto;

import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.RecursoHistoriaClinica;

import java.time.OffsetDateTime;

/**
 * Una lectura de una historia clínica (V19), con los nombres ya resueltos.
 *
 * @param usuarioNombre  nombre y apellido de quien leyó; {@code null} si el usuario ya no existe
 * @param pacienteNombre nombre y apellido del paciente; {@code null} si no existe o no se conoce
 * @param pacienteCi     cédula del paciente; {@code null} en los mismos casos
 * @param consultaId     solo para {@link RecursoHistoriaClinica#CONSULTA}
 * @param permitido      {@code false} si el sistema negó el acceso
 */
public record AccesoHistoriaClinicaDTO(Long id, OffsetDateTime fecha,
                                       Long usuarioId, String usuarioNombre, Perfil perfil,
                                       Long pacienteId, String pacienteNombre, String pacienteCi,
                                       RecursoHistoriaClinica recurso, Long consultaId, boolean permitido) {
}
