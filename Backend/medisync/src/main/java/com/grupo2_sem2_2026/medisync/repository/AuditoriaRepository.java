package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.dto.AuditoriaDTO;
import com.grupo2_sem2_2026.medisync.dto.AuditoriaFiltro;
import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import com.grupo2_sem2_2026.medisync.model.OperacionAuditoria;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.TipoActor;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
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

    /**
     * Tablas que el listado del administrador nunca muestra: notificaciones, dispositivos para
     * push y verificación en dos pasos. Se siguen auditando en la base; solo no se listan.
     */
    static final List<String> TABLAS_OCULTAS =
            List.of("notificacion", "token_fcm", "codigo_dos_pasos", "sesion_dos_pasos");

    /**
     * El registro es de un proceso «del sistema» que en realidad hace la propia persona, sin
     * sesión todavía: el registro público del paciente y la activación de la cuenta desde el
     * correo. Se lista como acción de esa persona (la de la fila afectada), no del sistema.
     */
    private static final String PROPIO = "(a.proceso_sistema in ('REGISTRO_PACIENTE', 'ACTIVACION_CUENTA')"
            + " and a.tabla in ('usuario', 'paciente'))";

    /** Id del autor tal como se lista (se conserva aunque la cuenta se haya borrado). */
    private static final String ACTOR_ORIGINAL = "(case when " + PROPIO
            + " then (a.fila_id ->> 'id')::bigint else a.usuario_id_original end)";

    /** Tablas de perfil: cada fila tiene el mismo id que su fila de usuario. */
    private static final String PERFILES = "('paciente', 'medico', 'funcionario', 'administrador')";

    /**
     * Una misma operación sobre una persona (alta, baja, modificación) escribe en {@code usuario}
     * y en la tabla de su perfil dentro de la misma transacción: las dos filas comparten id,
     * operación y {@code fecha_registro} (now() es la hora de inicio de la transacción). Se lista
     * una sola, la del perfil, y la de usuario se oculta.
     */
    private static final String ES_PARTE_DE_UN_PERFIL = "(a.tabla = 'usuario' and exists ("
            + "select 1 from public.auditoria b where b.tabla in " + PERFILES
            + " and b.fila_id = a.fila_id and b.operacion = a.operacion"
            + " and b.fecha_registro = a.fecha_registro))";

    /** Anuncio al que pertenece la fila (de la tabla anuncio o anuncio_imagen). */
    private static final String ANUNCIO_DE_A = "(case a.tabla when 'anuncio' then a.fila_id ->> 'id'"
            + " else a.fila_id ->> 'id_anuncio' end)";

    /**
     * Las imágenes de un anuncio se guardan en otra tabla, una fila por imagen, en la misma
     * transacción que el anuncio. Se oculta cada imagen que acompaña a su anuncio y, si solo se
     * tocaron imágenes, se deja una sola fila por operación; la cantidad viaja aparte.
     */
    private static final String ES_IMAGEN_AGRUPADA = "(a.tabla = 'anuncio_imagen' and ("
            + "exists (select 1 from public.auditoria b where b.tabla = 'anuncio'"
            + " and b.fila_id ->> 'id' = a.fila_id ->> 'id_anuncio' and b.fecha_registro = a.fecha_registro)"
            + " or exists (select 1 from public.auditoria c where c.tabla = 'anuncio_imagen'"
            + " and c.fila_id ->> 'id_anuncio' = a.fila_id ->> 'id_anuncio'"
            + " and c.fecha_registro = a.fecha_registro and c.id < a.id)))";

    private static final String DESDE = " from public.auditoria a"
            + " left join public.usuario u on u.id = " + ACTOR_ORIGINAL
            // fila de usuario de la misma operación: sus cambios se suman a los del perfil
            + " left join lateral (select par.datos_anteriores, par.datos_nuevos from public.auditoria par"
            + " where a.tabla in " + PERFILES + " and par.tabla = 'usuario' and par.fila_id = a.fila_id"
            + " and par.operacion = a.operacion and par.fecha_registro = a.fecha_registro"
            + " order by par.id desc limit 1) par on true"
            // imágenes agregadas y quitadas en la misma operación del anuncio
            + " left join lateral (select count(*) filter (where i.operacion = 'INSERT') as agregadas,"
            + " count(*) filter (where i.operacion = 'DELETE') as quitadas from public.auditoria i"
            + " where a.tabla in ('anuncio', 'anuncio_imagen') and i.tabla = 'anuncio_imagen'"
            + " and i.fila_id ->> 'id_anuncio' = " + ANUNCIO_DE_A
            + " and i.fecha_registro = a.fecha_registro) img on true";

    private static final String COLUMNAS = "select a.id, a.fecha_registro, a.esquema, a.tabla, a.operacion,"
            + " a.fila_id::text as fila_id, a.tipo_actor, " + PROPIO + " as propio,"
            + " " + ACTOR_ORIGINAL + " as actor_original, u.nombre, u.apellido,"
            + " u.ci, u.tipo, u.ruta_foto_perfil, a.proceso_sistema,"
            + " (case when par.datos_anteriores is not null and a.datos_anteriores is not null"
            + " then par.datos_anteriores || a.datos_anteriores else a.datos_anteriores end)::text as datos_anteriores,"
            + " (case when par.datos_nuevos is not null and a.datos_nuevos is not null"
            + " then par.datos_nuevos || a.datos_nuevos else a.datos_nuevos end)::text as datos_nuevos,"
            + " img.agregadas as imagenes_agregadas, img.quitadas as imagenes_quitadas";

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
        // tablas técnicas o de ruido que el administrador no ve (ni filtrando por ellas)
        condiciones.add("a.tabla not in (:tablasOcultas)");
        parametros.addValue("tablasOcultas", TABLAS_OCULTAS);
        condiciones.add("not " + ES_PARTE_DE_UN_PERFIL);
        condiciones.add("not " + ES_IMAGEN_AGRUPADA);
        // pruebas manuales sobre la base (proceso PRUEBA_…): no son acciones reales
        condiciones.add("(a.proceso_sistema is null or a.proceso_sistema not like 'PRUEBA\\_%')");
        if (filtro.tabla() != null) {
            condiciones.add("a.tabla = :tabla");
            parametros.addValue("tabla", filtro.tabla());
        }
        if (filtro.operacion() != null) {
            condiciones.add("a.operacion = :operacion");
            parametros.addValue("operacion", filtro.operacion().name());
        }
        if (filtro.usuarioId() != null) {
            condiciones.add(ACTOR_ORIGINAL + " = :usuarioId");
            parametros.addValue("usuarioId", filtro.usuarioId());
        }
        if (filtro.tipoActor() == TipoActor.SISTEMA) {
            condiciones.add("(a.tipo_actor = 'SISTEMA' and not " + PROPIO + ")");
        } else if (filtro.tipoActor() == TipoActor.USUARIO) {
            condiciones.add("(a.tipo_actor = 'USUARIO' or " + PROPIO + ")");
        }
        if (filtro.filaId() != null) {
            condiciones.add("a.fila_id ->> 'id' = :filaId");
            parametros.addValue("filaId", filtro.filaId().toString());
        }
        if (filtro.usuario() != null) {
            // nombre y apellido sin mayúsculas ni tildes (V11); los comodines del texto son literales
            String porNombre = "public.normalizar_busqueda(u.nombre || ' ' || u.apellido)"
                    + " like '%' || public.normalizar_busqueda(:usuario) || '%' escape '\\'";
            parametros.addValue("usuario", escaparComodines(filtro.usuario()));
            // cédula: solo dígitos de los dos lados («4.821.934-2» encuentra «48219342»)
            String digitos = filtro.usuario().replaceAll("[^0-9]", "");
            if (digitos.isEmpty()) {
                condiciones.add(porNombre);
            } else {
                condiciones.add("(" + porNombre
                        + " or regexp_replace(u.ci, '[^0-9]', '', 'g') like '%' || :cedula || '%')");
                parametros.addValue("cedula", digitos);
            }
        }
        if (filtro.perfil() != null) {
            condiciones.add("u.tipo = :perfil");
            parametros.addValue("perfil", filtro.perfil().name());
        }
        if (filtro.desde() != null) {
            condiciones.add("a.fecha_registro >= :desde");
            parametros.addValue("desde", inicioDelDia(filtro.desde()));
        }
        if (filtro.hasta() != null) {
            condiciones.add("a.fecha_registro < :hastaExclusivo");
            parametros.addValue("hastaExclusivo", inicioDelDia(filtro.hasta().plusDays(1)));
        }
        return " where " + String.join(" and ", condiciones);
    }

    private static String escaparComodines(String texto) {
        return texto.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_");
    }

    private static OffsetDateTime inicioDelDia(LocalDate fecha) {
        return fecha.atStartOfDay(ZONA_MONTEVIDEO).toOffsetDateTime();
    }

    private AuditoriaDTO aRegistro(ResultSet fila, int numeroFila) throws SQLException {
        long actorOriginal = fila.getLong("actor_original");
        Long usuarioId = fila.wasNull() ? null : actorOriginal;
        String nombre = fila.getString("nombre");
        String apellido = fila.getString("apellido");
        String tipo = fila.getString("tipo");
        String tabla = fila.getString("tabla");
        boolean deAnuncio = "anuncio".equals(tabla) || "anuncio_imagen".equals(tabla);
        // registro y activación: acción de la propia persona (procesoSistema dice cuál fue)
        TipoActor tipoActor = fila.getBoolean("propio")
                ? TipoActor.USUARIO : TipoActor.valueOf(fila.getString("tipo_actor"));
        return new AuditoriaDTO(
                fila.getLong("id"),
                fila.getObject("fecha_registro", OffsetDateTime.class),
                fila.getString("esquema"),
                fila.getString("tabla"),
                OperacionAuditoria.valueOf(fila.getString("operacion")),
                json(fila.getString("fila_id")),
                tipoActor,
                usuarioId,
                nombre == null ? null : nombre + " " + apellido,
                fila.getString("proceso_sistema"),
                json(fila.getString("datos_anteriores")),
                json(fila.getString("datos_nuevos")),
                fila.getString("ci"),
                tipo == null ? null : Perfil.valueOf(tipo),
                null,
                null,
                Map.of(),
                deAnuncio ? fila.getInt("imagenes_agregadas") : null,
                deAnuncio ? fila.getInt("imagenes_quitadas") : null,
                fila.getString("ruta_foto_perfil")
        );
    }

    private JsonNode json(String texto) {
        return texto == null ? null : objectMapper.readTree(texto);
    }
}
