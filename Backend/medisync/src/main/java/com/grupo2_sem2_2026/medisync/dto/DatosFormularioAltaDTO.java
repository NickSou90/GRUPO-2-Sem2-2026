package com.grupo2_sem2_2026.medisync.dto;

import java.util.List;

/**
 * Datos para armar el formulario del alta de turno: especialidades,
 * consultorios y médicos en una sola llamada
 * (RF-20, CU 4.1, pasos 1-2 — TurnoService.obtenerDatosFormularioAlta).
 */
public record DatosFormularioAltaDTO(List<EspecialidadDTO> especialidades, List<ConsultorioDTO> consultorios,
                                     List<UsuarioDTO> medicos) {
}
