package com.grupo2_sem2_2026.medisync.repository;

import java.sql.Date;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Time;
import java.time.format.DateTimeFormatter;
import java.util.HashMap;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import org.springframework.jdbc.core.namedparam.MapSqlParameterSource;
import org.springframework.jdbc.core.namedparam.NamedParameterJdbcTemplate;
import org.springframework.stereotype.Repository;

/**
 * Nombres legibles de las filas que menciona el registro de auditoría (el usuario, la reserva,
 * el turno… sobre el que se actuó, y los que aparecen en sus campos). Una consulta por tipo y
 * por página, nunca una por registro.
 *
 * <p>Seguridad: las etiquetas solo llevan nombre, apellido y cédula de las personas, fechas y
 * nombres de catálogo. Nunca correo, teléfono, domicilio ni datos clínicos.</p>
 */
@Repository
public class ReferenciasAuditoriaRepository {

    /** Tipos de referencia que se saben resolver. */
    public static final String USUARIO = "usuario";
    public static final String ESPECIALIDAD = "especialidad";
    public static final String CONSULTORIO = "consultorio";
    public static final String TURNO = "turno";
    public static final String RESERVA = "reserva";
    public static final String CONSULTA = "consulta";
    public static final String PASE = "pase";
    public static final String ANUNCIO = "anuncio";

    private static final DateTimeFormatter FECHA = DateTimeFormatter.ofPattern("dd/MM/yyyy");
    private static final DateTimeFormatter HORA = DateTimeFormatter.ofPattern("HH:mm");

    private static final String PERSONA = "%s %s (CI %s)";

    private final NamedParameterJdbcTemplate jdbc;

    public ReferenciasAuditoriaRepository(NamedParameterJdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    /**
     * Etiquetas de las filas pedidas, con clave {@code "<tipo>:<id>"}. Las que ya no existen no
     * aparecen en el mapa.
     */
    public Map<String, String> etiquetas(Map<String, Set<Long>> idsPorTipo) {
        Map<String, String> etiquetas = new HashMap<>();
        idsPorTipo.forEach((tipo, ids) -> {
            if (ids == null || ids.isEmpty()) {
                return;
            }
            String sql = CONSULTAS.get(tipo);
            if (sql == null) {
                return;
            }
            jdbc.query(sql, new MapSqlParameterSource("ids", ids), (ResultSet fila) -> {
                etiquetas.put(tipo + ":" + fila.getLong("id"), etiqueta(tipo, fila));
            });
        });
        return etiquetas;
    }

    private static final Map<String, String> CONSULTAS = Map.of(
            USUARIO, "select id, nombre, apellido, ci from public.usuario where id in (:ids)",
            ESPECIALIDAD, "select id, nombre from public.especialidad where id in (:ids)",
            CONSULTORIO, "select id, numero, piso from public.consultorio where id in (:ids)",
            TURNO, "select t.id, t.dia, t.hora_inicio, t.hora_fin, e.nombre as especialidad,"
                    + " m.nombre as medico_nombre, m.apellido as medico_apellido, c.numero as consultorio"
                    + " from public.turno_semanal t"
                    + " join public.especialidad e on e.id = t.id_especialidad"
                    + " join public.usuario m on m.id = t.id_medico"
                    + " join public.consultorio c on c.id = t.id_consultorio"
                    + " where t.id in (:ids)",
            RESERVA, "select r.id, r.fecha, r.hora, p.nombre, p.apellido, p.ci, e.nombre as especialidad,"
                    + " m.nombre as medico_nombre, m.apellido as medico_apellido"
                    + " from public.reserva_orden r"
                    + " join public.usuario p on p.id = r.id_paciente"
                    + " join public.turno_semanal t on t.id = r.id_turno"
                    + " join public.especialidad e on e.id = t.id_especialidad"
                    + " join public.usuario m on m.id = t.id_medico"
                    + " where r.id in (:ids)",
            // solo quién, con quién y cuándo: nunca motivo, diagnóstico ni tratamiento
            CONSULTA, "select co.id, r.fecha, p.nombre, p.apellido, p.ci, e.nombre as especialidad,"
                    + " m.nombre as medico_nombre, m.apellido as medico_apellido"
                    + " from public.consulta co"
                    + " join public.reserva_orden r on r.id = co.id_reserva"
                    + " join public.usuario p on p.id = r.id_paciente"
                    + " join public.turno_semanal t on t.id = r.id_turno"
                    + " join public.especialidad e on e.id = t.id_especialidad"
                    + " join public.usuario m on m.id = t.id_medico"
                    + " where co.id in (:ids)",
            PASE, "select pa.id, pa.fecha_validez, p.nombre, p.apellido, p.ci, e.nombre as especialidad"
                    + " from public.pase pa"
                    + " join public.usuario p on p.id = pa.id_paciente"
                    + " join public.especialidad e on e.id = pa.id_especialidad"
                    + " where pa.id in (:ids)",
            ANUNCIO, "select id, titulo from public.anuncio where id in (:ids)"
    );

    private static String etiqueta(String tipo, ResultSet fila) throws SQLException {
        return switch (tipo) {
            case USUARIO -> persona(fila, "nombre", "apellido", "ci");
            case ESPECIALIDAD -> fila.getString("nombre");
            case CONSULTORIO -> "Consultorio " + fila.getInt("numero") + " (piso " + fila.getInt("piso") + ")";
            case TURNO -> dia(fila.getString("dia")) + " " + hora(fila.getTime("hora_inicio"))
                    + "–" + hora(fila.getTime("hora_fin")) + " · " + fila.getString("especialidad")
                    + " con " + medico(fila) + " · Consultorio " + fila.getInt("consultorio");
            case RESERVA -> fecha(fila.getDate("fecha")) + " " + hora(fila.getTime("hora")) + " · "
                    + persona(fila, "nombre", "apellido", "ci") + " · "
                    + fila.getString("especialidad") + " con " + medico(fila);
            case CONSULTA -> fecha(fila.getDate("fecha")) + " · " + persona(fila, "nombre", "apellido", "ci")
                    + " · " + fila.getString("especialidad") + " con " + medico(fila);
            case PASE -> persona(fila, "nombre", "apellido", "ci") + " para " + fila.getString("especialidad")
                    + ", vence " + fecha(fila.getDate("fecha_validez"));
            case ANUNCIO -> "«" + fila.getString("titulo") + "»";
            default -> throw new IllegalArgumentException(tipo);
        };
    }

    private static String persona(ResultSet fila, String nombre, String apellido, String ci) throws SQLException {
        return PERSONA.formatted(fila.getString(nombre), fila.getString(apellido), fila.getString(ci));
    }

    private static String medico(ResultSet fila) throws SQLException {
        return fila.getString("medico_nombre") + " " + fila.getString("medico_apellido");
    }

    private static String fecha(Date fecha) {
        return fecha == null ? "?" : fecha.toLocalDate().format(FECHA);
    }

    private static String hora(Time hora) {
        return hora == null ? "?" : hora.toLocalTime().format(HORA);
    }

    /** «MIERCOLES» → «Miércoles». */
    static String dia(String dia) {
        if (dia == null || dia.isBlank()) {
            return "?";
        }
        return switch (dia.toUpperCase(Locale.ROOT)) {
            case "MIERCOLES" -> "Miércoles";
            case "SABADO" -> "Sábado";
            default -> dia.charAt(0) + dia.substring(1).toLowerCase(Locale.ROOT);
        };
    }
}
