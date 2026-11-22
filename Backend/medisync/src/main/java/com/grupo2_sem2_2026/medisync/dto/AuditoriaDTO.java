package com.grupo2_sem2_2026.medisync.dto;

import com.fasterxml.jackson.annotation.JsonIgnore;
import com.grupo2_sem2_2026.medisync.model.OperacionAuditoria;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.TipoActor;
import java.time.OffsetDateTime;
import java.util.Map;
import tools.jackson.databind.JsonNode;

/**
 * Registro de auditoría devuelto al administrador. {@code usuarioId} es el id del actor humano
 * (nulo si fue el sistema) y se conserva aunque el usuario se haya borrado; {@code actorNombre},
 * {@code actorCedula}, {@code actorPerfil} y {@code actorUrlFoto} son nulos en ese caso y
 * cuando el actor es el sistema. {@code actorUrlFoto} es una URL firmada de corta duración (nula
 * si no tiene foto o no se pudo firmar). {@code procesoSistema} viene para el sistema y para
 * las acciones que la propia persona hace sin sesión (REGISTRO_PACIENTE, ACTIVACION_CUENTA): esas
 * llegan con {@code tipoActor} USUARIO y la persona como autor. Los procesos de prueba
 * ({@code PRUEBA_…}) no se listan.
 * {@code datosAnteriores} y {@code datosNuevos} son el estado de la fila (nulos según la
 * operación), sin columnas internas; en {@code consulta} no incluyen datos clínicos.
 *
 * <p>Una misma operación se lista una sola vez: la fila de {@code usuario} se une a la de su
 * perfil, y las imágenes de un anuncio a su anuncio (o en una sola fila si solo se tocaron
 * imágenes).</p>
 *
 * @param objeto            sobre qué se actuó, con nombre: «Paciente Juan Pérez (CI 123)»,
 *                          «Reserva 20/11/2026 10:30 · …»; nulo si no hay descripción
 * @param referencias       nombres de las filas que aparecen en los datos, con clave
 *                          {@code "<tipo>:<id>"} (tipos: usuario, especialidad, consultorio,
 *                          turno, reserva, consulta, pase)
 * @param imagenesAgregadas imágenes agregadas en la misma operación (solo anuncios; nulo en otras)
 * @param imagenesQuitadas  imágenes quitadas en la misma operación (solo anuncios; nulo en otras)
 * @param actorRutaFoto     ruta interna de la foto en Storage: la usa el servicio para firmar la
 *                          URL y nunca se envía al cliente
 */
public record AuditoriaDTO(Long id, OffsetDateTime fechaRegistro, String esquema, String tabla,
                           OperacionAuditoria operacion, JsonNode filaId, TipoActor tipoActor,
                           Long usuarioId, String actorNombre, String procesoSistema,
                           JsonNode datosAnteriores, JsonNode datosNuevos,
                           String actorCedula, Perfil actorPerfil, String actorUrlFoto,
                           String objeto, Map<String, String> referencias,
                           Integer imagenesAgregadas, Integer imagenesQuitadas,
                           @JsonIgnore String actorRutaFoto) {

    /** Sin datos del actor ni detalle. */
    public AuditoriaDTO(Long id, OffsetDateTime fechaRegistro, String esquema, String tabla,
                        OperacionAuditoria operacion, JsonNode filaId, TipoActor tipoActor,
                        Long usuarioId, String actorNombre, String procesoSistema,
                        JsonNode datosAnteriores, JsonNode datosNuevos) {
        this(id, fechaRegistro, esquema, tabla, operacion, filaId, tipoActor, usuarioId, actorNombre,
                procesoSistema, datosAnteriores, datosNuevos, null, null, null, null, Map.of(), null, null, null);
    }

    /** Copia con la URL firmada de la foto del actor. */
    public AuditoriaDTO conUrlFoto(String url) {
        return new AuditoriaDTO(id, fechaRegistro, esquema, tabla, operacion, filaId, tipoActor, usuarioId,
                actorNombre, procesoSistema, datosAnteriores, datosNuevos, actorCedula, actorPerfil, url,
                objeto, referencias, imagenesAgregadas, imagenesQuitadas, actorRutaFoto);
    }

    /** Copia con el objeto, las referencias y los datos ya depurados. */
    public AuditoriaDTO conDetalle(String objeto, Map<String, String> referencias,
                                   JsonNode anteriores, JsonNode nuevos) {
        return new AuditoriaDTO(id, fechaRegistro, esquema, tabla, operacion, filaId, tipoActor, usuarioId,
                actorNombre, procesoSistema, anteriores, nuevos, actorCedula, actorPerfil, actorUrlFoto,
                objeto, referencias, imagenesAgregadas, imagenesQuitadas, actorRutaFoto);
    }
}
