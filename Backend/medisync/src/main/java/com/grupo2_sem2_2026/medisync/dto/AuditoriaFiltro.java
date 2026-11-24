package com.grupo2_sem2_2026.medisync.dto;

import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import com.grupo2_sem2_2026.medisync.model.OperacionAuditoria;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.TipoActor;
import java.time.LocalDate;

/**
 * Filtros combinables del listado de auditoría (AuditoriaService.listarAuditoria). Todos son
 * opcionales. {@code desde} y {@code hasta} son fechas inclusivas en hora de Montevideo;
 * {@code usuarioId} es el actor (aunque su cuenta ya se haya borrado); {@code filaId} es el
 * {@code id} de la fila afectada y exige {@code tabla}. {@code orden} se aplica a la fecha de
 * registro (por defecto DESC: lo más reciente primero).
 *
 * @param usuario texto parcial del actor: nombre y apellido (sin distinguir mayúsculas ni
 *                tildes) o cédula (solo dígitos, ignora puntos y guiones). Solo encuentra
 *                actores cuya cuenta sigue existiendo.
 * @param perfil  tipo de usuario del actor (PACIENTE, MEDICO, FUNCIONARIO, ADMINISTRADOR).
 *                Como {@code usuario}, depende de que la cuenta siga existiendo.
 */
public record AuditoriaFiltro(String tabla, OperacionAuditoria operacion, Long usuarioId,
                              TipoActor tipoActor, Long filaId, LocalDate desde, LocalDate hasta,
                              DireccionOrden orden, String usuario, Perfil perfil) {

    /** Sin filtro de texto ni de perfil. */
    public AuditoriaFiltro(String tabla, OperacionAuditoria operacion, Long usuarioId,
                           TipoActor tipoActor, Long filaId, LocalDate desde, LocalDate hasta,
                           DireccionOrden orden) {
        this(tabla, operacion, usuarioId, tipoActor, filaId, desde, hasta, orden, null, null);
    }
}
