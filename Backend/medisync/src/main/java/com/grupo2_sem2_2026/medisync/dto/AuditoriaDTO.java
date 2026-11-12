package com.grupo2_sem2_2026.medisync.dto;

import com.grupo2_sem2_2026.medisync.model.OperacionAuditoria;
import com.grupo2_sem2_2026.medisync.model.TipoActor;
import java.time.OffsetDateTime;
import tools.jackson.databind.JsonNode;

/**
 * Registro de auditoría devuelto al administrador. {@code usuarioId} es el id del actor humano
 * (nulo si fue el sistema) y se conserva aunque el usuario se haya borrado; {@code actorNombre}
 * es nulo en ese caso y cuando el actor es el sistema. {@code procesoSistema} solo viene para
 * el sistema. {@code datosAnteriores} y {@code datosNuevos} son el estado de la fila (nulos
 * según la operación); en {@code consulta} no incluyen datos clínicos.
 */
public record AuditoriaDTO(Long id, OffsetDateTime fechaRegistro, String esquema, String tabla,
                           OperacionAuditoria operacion, JsonNode filaId, TipoActor tipoActor,
                           Long usuarioId, String actorNombre, String procesoSistema,
                           JsonNode datosAnteriores, JsonNode datosNuevos) {
}
