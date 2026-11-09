package com.grupo2_sem2_2026.medisync.dto;

import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import com.grupo2_sem2_2026.medisync.model.OperacionAuditoria;
import com.grupo2_sem2_2026.medisync.model.TipoActor;
import java.time.LocalDate;

/**
 * Filtros combinables del listado de auditoría (AuditoriaService.listarAuditoria). Todos son
 * opcionales. {@code desde} y {@code hasta} son fechas inclusivas en hora de Montevideo;
 * {@code usuarioId} es el actor (aunque su cuenta ya se haya borrado); {@code filaId} es el
 * {@code id} de la fila afectada y exige {@code tabla}. {@code orden} se aplica a la fecha de
 * registro (por defecto DESC: lo más reciente primero).
 */
public record AuditoriaFiltro(String tabla, OperacionAuditoria operacion, Long usuarioId,
                              TipoActor tipoActor, Long filaId, LocalDate desde, LocalDate hasta,
                              DireccionOrden orden) {
}
