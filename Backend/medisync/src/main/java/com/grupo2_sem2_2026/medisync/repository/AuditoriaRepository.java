package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.dto.AuditoriaDTO;
import com.grupo2_sem2_2026.medisync.dto.AuditoriaFiltro;
import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import com.grupo2_sem2_2026.medisync.model.OperacionAuditoria;
import com.grupo2_sem2_2026.medisync.model.TipoActor;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.List;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.jdbc.core.namedparam.MapSqlParameterSource;
import org.springframework.jdbc.core.namedparam.NamedParameterJdbcTemplate;
import org.springframework.stereotype.Repository;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.ObjectMapper;

/**
 * Lectura de {@code public.auditoria} (migración V5). Es solo lectura: la tabla la escribe el
 * trigger {@code auditar_cambio()}, por eso no hay entidad JPA. Las columnas {@code jsonb} se
 * leen como texto y se convierten a {@link JsonNode}.
 *
 * <p>El WHERE se arma con fragmentos fijos y cada valor del filtro viaja como parámetro
 * enlazado; la dirección del orden sale de un enum, nunca del cliente.</p>
 */
@Repository
public class AuditoriaRepository {

    private static final ZoneId ZONA_MONTEVIDEO = ZoneId.of("America/Montevideo");

    private static final String DESDE = " from public.auditoria a"
            + " left join public.usuario u on u.id = a.usuario_id";

    private static final String COLUMNAS = "select a.id, a.fecha_registro, a.esquema, a.tabla, a.operacion,"
            + " a.fila_id::text as fila_id, a.tipo_actor, a.usuario_id_original, u.nombre, u.apellido,"
            + " a.proceso_sistema, a.datos_anteriores::text as datos_anteriores,"
            + " a.datos_nuevos::text as datos_nuevos";

    private final NamedParameterJdbcTemplate jdbc;
    private final ObjectMapper objectMapper;

    public AuditoriaRepository(NamedParameterJdbcTemplate jdbc, ObjectMapper objectMapper) {
        this.jdbc = jdbc;
        this.objectMapper = objectMapper;
    }

    /** Página de registros que cumplen el filtro, ordenados por fecha de registro y luego por id. */
    public Page<AuditoriaDTO> buscar(AuditoriaFiltro filtro, Pageable pageable) {
        MapSqlParameterSource parametros = new MapSqlParameterSource();
        String where = condiciones(filtro, parametros);

        Long total = jdbc.queryForObject("select count(*)" + DESDE + where, parametros, Long.class);
        String direccion = filtro.orden() == DireccionOrden.ASC ? "asc" : "desc";
        parametros.addValue("limite", pageable.getPageSize());
        parametros.addValue("desplazamiento", pageable.getOffset());
        List<AuditoriaDTO> registros = jdbc.query(
                COLUMNAS + DESDE + where + " order by a.fecha_registro " + direccion + ", a.id " + direccion
                        + " limit :limite offset :desplazamiento",
                parametros, this::aRegistro);
        return new PageImpl<>(registros, pageable, total == null ? 0 : total);
    }

    private static String condiciones(AuditoriaFiltro filtro, MapSqlParameterSource parametros) {
        List<String> condiciones = new ArrayList<>();
        if (filtro.tabla() != null) {
            condiciones.add("a.tabla = :tabla");
            parametros.addValue("tabla", filtro.tabla());
        }
        if (filtro.operacion() != null) {
            condiciones.add("a.operacion = :operacion");
            parametros.addValue("operacion", filtro.operacion().name());
        }
        if (filtro.usuarioId() != null) {
            condiciones.add("a.usuario_id_original = :usuarioId");
            parametros.addValue("usuarioId", filtro.usuarioId());
        }
        if (filtro.tipoActor() != null) {
            condiciones.add("a.tipo_actor = :tipoActor");
            parametros.addValue("tipoActor", filtro.tipoActor().name());
        }
        if (filtro.filaId() != null) {
            condiciones.add("a.fila_id ->> 'id' = :filaId");
            parametros.addValue("filaId", filtro.filaId().toString());
        }
        if (filtro.desde() != null) {
            condiciones.add("a.fecha_registro >= :desde");
            parametros.addValue("desde", inicioDelDia(filtro.desde()));
        }
        if (filtro.hasta() != null) {
            condiciones.add("a.fecha_registro < :hastaExclusivo");
            parametros.addValue("hastaExclusivo", inicioDelDia(filtro.hasta().plusDays(1)));
        }
        return condiciones.isEmpty() ? "" : " where " + String.join(" and ", condiciones);
    }

    private static OffsetDateTime inicioDelDia(LocalDate fecha) {
        return fecha.atStartOfDay(ZONA_MONTEVIDEO).toOffsetDateTime();
    }

    private AuditoriaDTO aRegistro(ResultSet fila, int numeroFila) throws SQLException {
        long usuarioOriginal = fila.getLong("usuario_id_original");
        Long usuarioId = fila.wasNull() ? null : usuarioOriginal;
        String nombre = fila.getString("nombre");
        String apellido = fila.getString("apellido");
        return new AuditoriaDTO(
                fila.getLong("id"),
                fila.getObject("fecha_registro", OffsetDateTime.class),
                fila.getString("esquema"),
                fila.getString("tabla"),
                OperacionAuditoria.valueOf(fila.getString("operacion")),
                json(fila.getString("fila_id")),
                TipoActor.valueOf(fila.getString("tipo_actor")),
                usuarioId,
                nombre == null ? null : nombre + " " + apellido,
                fila.getString("proceso_sistema"),
                json(fila.getString("datos_anteriores")),
                json(fila.getString("datos_nuevos"))
        );
    }

    private JsonNode json(String texto) {
        return texto == null ? null : objectMapper.readTree(texto);
    }
}
