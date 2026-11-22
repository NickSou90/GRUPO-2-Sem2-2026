package com.grupo2_sem2_2026.medisync.service;

import static com.grupo2_sem2_2026.medisync.repository.ReferenciasAuditoriaRepository.ANUNCIO;
import static com.grupo2_sem2_2026.medisync.repository.ReferenciasAuditoriaRepository.CONSULTA;
import static com.grupo2_sem2_2026.medisync.repository.ReferenciasAuditoriaRepository.CONSULTORIO;
import static com.grupo2_sem2_2026.medisync.repository.ReferenciasAuditoriaRepository.ESPECIALIDAD;
import static com.grupo2_sem2_2026.medisync.repository.ReferenciasAuditoriaRepository.PASE;
import static com.grupo2_sem2_2026.medisync.repository.ReferenciasAuditoriaRepository.RESERVA;
import static com.grupo2_sem2_2026.medisync.repository.ReferenciasAuditoriaRepository.TURNO;
import static com.grupo2_sem2_2026.medisync.repository.ReferenciasAuditoriaRepository.USUARIO;

import com.grupo2_sem2_2026.medisync.dto.AuditoriaDTO;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.TreeSet;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.node.ObjectNode;

/**
 * Detalle legible de los registros de auditoría: sobre qué se actuó («Paciente Juan Pérez (CI
 * 123)») y los nombres de las filas que aparecen en sus campos ({@code id_turno},
 * {@code id_paciente}…). Sin acceso a la base: recibe las etiquetas ya resueltas.
 */
final class DetalleAuditoria {

    /** Campo de los datos → tipo de referencia. */
    static final Map<String, String> CAMPOS_REFERENCIA = Map.of(
            "id_paciente", USUARIO,
            "id_medico", USUARIO,
            "id_funcionario", USUARIO,
            "id_usuario", USUARIO,
            "id_especialidad", ESPECIALIDAD,
            "id_consultorio", CONSULTORIO,
            "id_turno", TURNO,
            "id_reserva", RESERVA,
            "id_consulta", CONSULTA,
            "id_pase", PASE);

    /** Columnas internas que nunca se envían al cliente. */
    static final List<String> CAMPOS_INTERNOS = List.of("auth_id", "ruta_foto_perfil");

    /** Tabla → tipo de referencia de la propia fila. */
    private static final Map<String, String> TIPO_DE_TABLA = Map.of(
            "usuario", USUARIO,
            "paciente", USUARIO,
            "medico", USUARIO,
            "funcionario", USUARIO,
            "administrador", USUARIO,
            "especialidad", ESPECIALIDAD,
            "consultorio", CONSULTORIO,
            "turno_semanal", TURNO,
            "reserva_orden", RESERVA,
            "consulta", CONSULTA);

    private static final Map<String, String> TIPO_DE_TABLA_EXTRA = Map.of("pase", PASE, "anuncio", ANUNCIO);

    private DetalleAuditoria() {
    }

    /** Ids a resolver de una página, agrupados por tipo. */
    static Map<String, Set<Long>> idsAResolver(List<AuditoriaDTO> registros) {
        Map<String, Set<Long>> ids = new HashMap<>();
        for (AuditoriaDTO registro : registros) {
            String tipo = tipoDeTabla(registro.tabla());
            Long propio = idFila(registro);
            if (tipo != null && propio != null) {
                ids.computeIfAbsent(tipo, t -> new TreeSet<>()).add(propio);
            }
            agregarCampos(ids, registro.datosAnteriores());
            agregarCampos(ids, registro.datosNuevos());
            if ("anuncio_imagen".equals(registro.tabla())) {
                Long anuncio = numero(datos(registro), "id_anuncio");
                if (anuncio != null) {
                    ids.computeIfAbsent(ANUNCIO, t -> new TreeSet<>()).add(anuncio);
                }
            }
        }
        return ids;
    }

    /** Copia del registro con su objeto, sus referencias y sin columnas internas. */
    static AuditoriaDTO completar(AuditoriaDTO registro, Map<String, String> etiquetas) {
        Map<String, String> referencias = new LinkedHashMap<>();
        for (JsonNode datos : new JsonNode[] {registro.datosAnteriores(), registro.datosNuevos()}) {
            if (datos == null) {
                continue;
            }
            CAMPOS_REFERENCIA.forEach((campo, tipo) -> {
                Long id = numero(datos, campo);
                String clave = tipo + ":" + id;
                if (id != null && etiquetas.containsKey(clave)) {
                    referencias.put(clave, etiquetas.get(clave));
                }
            });
        }
        boolean cambioFoto = registro.datosAnteriores() != null && registro.datosNuevos() != null
                && !Objects.equals(texto(registro.datosAnteriores(), "ruta_foto_perfil"),
                        texto(registro.datosNuevos(), "ruta_foto_perfil"));
        return registro.conDetalle(objeto(registro, etiquetas), referencias,
                sinInternos(registro.datosAnteriores(), cambioFoto, true),
                sinInternos(registro.datosNuevos(), cambioFoto, false));
    }

    /** Sobre qué se actuó, con nombre; {@code null} si la tabla no tiene descripción. */
    static String objeto(AuditoriaDTO registro, Map<String, String> etiquetas) {
        JsonNode datos = datos(registro);
        Long id = idFila(registro);
        String tipo = tipoDeTabla(registro.tabla());
        String etiqueta = tipo == null || id == null ? null : etiquetas.get(tipo + ":" + id);
        return switch (registro.tabla()) {
            // personas: solo nombre y CI (el tipo ya lo dice la acción o la cabecera)
            case "usuario" -> etiqueta != null ? etiqueta : personaDe(datos, id);
            case "paciente", "medico", "funcionario", "administrador" -> oEliminado(etiqueta, id);
            case "especialidad" -> "Especialidad " + (etiqueta != null ? etiqueta : oEliminado(texto(datos, "nombre"), id));
            case "consultorio" -> etiqueta != null ? etiqueta : consultorioDe(datos, id);
            case "turno_semanal" -> "Turno " + oEliminado(etiqueta, id);
            case "reserva_orden" -> "Reserva " + oEliminado(etiqueta, id);
            case "consulta" -> "Consulta " + oEliminado(etiqueta, id);
            case "pase" -> "Pase de " + oEliminado(etiqueta, id);
            case "anuncio" -> "Anuncio " + (etiqueta != null ? etiqueta : tituloDe(datos, id));
            case "medico_especialidad" -> "Médico "
                    + oEliminado(etiquetas.get(USUARIO + ":" + numero(datos, "id_medico")), numero(datos, "id_medico"))
                    + " en " + oEliminado(etiquetas.get(ESPECIALIDAD + ":" + numero(datos, "id_especialidad")),
                    numero(datos, "id_especialidad"));
            case "anuncio_imagen" -> "Anuncio "
                    + oEliminado(etiquetas.get(ANUNCIO + ":" + numero(datos, "id_anuncio")), numero(datos, "id_anuncio"));
            default -> null;
        };
    }

    private static String tipoDeTabla(String tabla) {
        String tipo = TIPO_DE_TABLA.get(tabla);
        return tipo != null ? tipo : TIPO_DE_TABLA_EXTRA.get(tabla);
    }

    private static void agregarCampos(Map<String, Set<Long>> ids, JsonNode datos) {
        if (datos == null) {
            return;
        }
        CAMPOS_REFERENCIA.forEach((campo, tipo) -> {
            Long id = numero(datos, campo);
            if (id != null) {
                ids.computeIfAbsent(tipo, t -> new TreeSet<>()).add(id);
            }
        });
    }

    /** Estado de la fila: el nuevo o, en una baja, el anterior. */
    private static JsonNode datos(AuditoriaDTO registro) {
        return registro.datosNuevos() != null ? registro.datosNuevos() : registro.datosAnteriores();
    }

    private static Long idFila(AuditoriaDTO registro) {
        return numero(registro.filaId(), "id");
    }

    private static Long numero(JsonNode nodo, String campo) {
        if (nodo == null) {
            return null;
        }
        JsonNode valor = nodo.get(campo);
        return valor != null && valor.isNumber() ? valor.asLong() : null;
    }

    private static String texto(JsonNode nodo, String campo) {
        if (nodo == null) {
            return null;
        }
        JsonNode valor = nodo.get(campo);
        return valor != null && valor.isString() ? valor.asString() : null;
    }

    private static String oEliminado(String etiqueta, Long id) {
        if (etiqueta != null) {
            return etiqueta;
        }
        return id == null ? "(ya no existe)" : "#" + id + " (ya no existe)";
    }

    /** Datos de la persona desde la propia fila de usuario (sirve también si ya se borró). */
    private static String personaDe(JsonNode datos, Long id) {
        String nombre = texto(datos, "nombre");
        String apellido = texto(datos, "apellido");
        String ci = texto(datos, "ci");
        if (nombre == null && apellido == null) {
            return oEliminado(null, id);
        }
        String completo = ((nombre == null ? "" : nombre) + " " + (apellido == null ? "" : apellido)).trim();
        return ci == null ? completo : completo + " (CI " + ci + ")";
    }

    private static String consultorioDe(JsonNode datos, Long id) {
        Long numero = numero(datos, "numero");
        Long piso = numero(datos, "piso");
        if (numero == null) {
            return "Consultorio " + oEliminado(null, id);
        }
        return "Consultorio " + numero + (piso == null ? "" : " (piso " + piso + ")");
    }

    private static String tituloDe(JsonNode datos, Long id) {
        String titulo = texto(datos, "titulo");
        return titulo == null ? oEliminado(null, id) : "«" + titulo + "»";
    }

    /**
     * Datos sin columnas internas. Si cambió la foto de perfil, la ruta (interna) se reemplaza
     * por {@code foto_perfil}: «Sin foto», «Foto anterior» o «Foto nueva».
     */
    private static JsonNode sinInternos(JsonNode datos, boolean cambioFoto, boolean anterior) {
        if (!(datos instanceof ObjectNode objeto)) {
            return datos;
        }
        ObjectNode copia = objeto.deepCopy();
        if (cambioFoto) {
            boolean tiene = texto(objeto, "ruta_foto_perfil") != null;
            copia.put("foto_perfil", !tiene ? "Sin foto" : anterior ? "Foto anterior" : "Foto nueva");
        }
        CAMPOS_INTERNOS.forEach(copia::remove);
        return copia;
    }
}
