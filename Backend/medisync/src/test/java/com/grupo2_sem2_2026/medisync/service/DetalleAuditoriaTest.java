package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.AuditoriaDTO;
import com.grupo2_sem2_2026.medisync.model.OperacionAuditoria;
import com.grupo2_sem2_2026.medisync.model.TipoActor;
import org.junit.jupiter.api.Test;
import tools.jackson.databind.json.JsonMapper;

import java.time.OffsetDateTime;
import java.util.List;
import java.util.Map;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNull;

/** Descripción legible de los registros de auditoría (sin base). */
class DetalleAuditoriaTest {

    private static final JsonMapper JSON = JsonMapper.builder().build();

    private static AuditoriaDTO registro(String tabla, OperacionAuditoria operacion, String fila,
                                         String anteriores, String nuevos) {
        return new AuditoriaDTO(1L, OffsetDateTime.parse("2026-11-20T10:00:00-03:00"), "public", tabla, operacion,
                JSON.readTree(fila), TipoActor.USUARIO, 7L, "Ana Pérez", null,
                anteriores == null ? null : JSON.readTree(anteriores),
                nuevos == null ? null : JSON.readTree(nuevos));
    }

    @Test
    void juntaLaFilaPropiaYLosIdsDeLosCampos() {
        AuditoriaDTO turno = registro("turno_semanal", OperacionAuditoria.UPDATE, "{\"id\": 3}",
                "{\"id\": 3, \"id_medico\": 10, \"id_especialidad\": 2, \"id_consultorio\": 4}",
                "{\"id\": 3, \"id_medico\": 11, \"id_especialidad\": 2, \"id_consultorio\": 4}");

        Map<String, Set<Long>> ids = DetalleAuditoria.idsAResolver(List.of(turno));

        assertEquals(Set.of(3L), ids.get("turno"));
        assertEquals(Set.of(10L, 11L), ids.get("usuario"));
        assertEquals(Set.of(2L), ids.get("especialidad"));
        assertEquals(Set.of(4L), ids.get("consultorio"));
    }

    @Test
    void describeCadaTablaConNombres() {
        Map<String, String> etiquetas = Map.of(
                "usuario:5", "Juan Pérez (CI 123)",
                "usuario:10", "Ana Gómez (CI 456)",
                "especialidad:2", "Cardiología",
                "reserva:8", "20/11/2026 10:30 · Juan Pérez (CI 123) · Cardiología con Ana Gómez");

        assertEquals("Juan Pérez (CI 123)", DetalleAuditoria.objeto(
                registro("paciente", OperacionAuditoria.UPDATE, "{\"id\": 5}", "{\"id\": 5}", "{\"id\": 5}"), etiquetas));
        assertEquals("Reserva 20/11/2026 10:30 · Juan Pérez (CI 123) · Cardiología con Ana Gómez",
                DetalleAuditoria.objeto(registro("reserva_orden", OperacionAuditoria.INSERT, "{\"id\": 8}", null,
                        "{\"id\": 8}"), etiquetas));
        assertEquals("Médico Ana Gómez (CI 456) en Cardiología", DetalleAuditoria.objeto(
                registro("medico_especialidad", OperacionAuditoria.INSERT, "{\"id_medico\": 10, \"id_especialidad\": 2}",
                        null, "{\"id_medico\": 10, \"id_especialidad\": 2}"), etiquetas));
    }

    @Test
    void unaFilaBorradaSeDescribeConSuPropioEstadoAnterior() {
        AuditoriaDTO usuarioBorrado = registro("usuario", OperacionAuditoria.DELETE, "{\"id\": 30}",
                "{\"id\": 30, \"tipo\": \"MEDICO\", \"nombre\": \"Luis\", \"apellido\": \"Sosa\", \"ci\": \"789\"}", null);
        AuditoriaDTO especialidadBorrada = registro("especialidad", OperacionAuditoria.DELETE, "{\"id\": 9}",
                "{\"id\": 9, \"nombre\": \"Urología\"}", null);
        AuditoriaDTO reservaBorrada = registro("reserva_orden", OperacionAuditoria.DELETE, "{\"id\": 40}",
                "{\"id\": 40}", null);

        assertEquals("Luis Sosa (CI 789)", DetalleAuditoria.objeto(usuarioBorrado, Map.of()));
        assertEquals("Especialidad Urología", DetalleAuditoria.objeto(especialidadBorrada, Map.of()));
        assertEquals("Reserva #40 (ya no existe)", DetalleAuditoria.objeto(reservaBorrada, Map.of()));
    }

    @Test
    void completarQuitaLasColumnasInternasYDejaSoloLasReferenciasDelRegistro() {
        AuditoriaDTO usuario = registro("usuario", OperacionAuditoria.UPDATE, "{\"id\": 5}",
                "{\"id\": 5, \"auth_id\": \"x\", \"ruta_foto_perfil\": \"5/a.jpg\", \"telefono\": \"099\"}",
                "{\"id\": 5, \"auth_id\": \"x\", \"ruta_foto_perfil\": \"5/b.jpg\", \"telefono\": \"098\"}");

        AuditoriaDTO completo = DetalleAuditoria.completar(usuario,
                Map.of("usuario:5", "Juan Pérez (CI 123)", "usuario:99", "Otra persona (CI 1)"));

        assertFalse(completo.datosAnteriores().has("auth_id"));
        assertFalse(completo.datosNuevos().has("ruta_foto_perfil"));
        assertEquals("098", completo.datosNuevos().get("telefono").asString());
        assertEquals("Juan Pérez (CI 123)", completo.objeto());
        assertEquals(Map.of(), completo.referencias());
        // la ruta cambió: viaja como dato legible, nunca la ruta
        assertEquals("Foto anterior", completo.datosAnteriores().get("foto_perfil").asString());
        assertEquals("Foto nueva", completo.datosNuevos().get("foto_perfil").asString());
    }

    @Test
    void quitarLaFotoSeVeComoSinFotoYSinCambioNoSeAgrega() {
        AuditoriaDTO quitada = registro("usuario", OperacionAuditoria.UPDATE, "{\"id\": 5}",
                "{\"id\": 5, \"ruta_foto_perfil\": \"5/a.jpg\"}", "{\"id\": 5, \"ruta_foto_perfil\": null}");
        AuditoriaDTO otroCambio = registro("usuario", OperacionAuditoria.UPDATE, "{\"id\": 5}",
                "{\"id\": 5, \"ruta_foto_perfil\": \"5/a.jpg\", \"telefono\": \"1\"}",
                "{\"id\": 5, \"ruta_foto_perfil\": \"5/a.jpg\", \"telefono\": \"2\"}");

        AuditoriaDTO sinFoto = DetalleAuditoria.completar(quitada, Map.of());
        assertEquals("Foto anterior", sinFoto.datosAnteriores().get("foto_perfil").asString());
        assertEquals("Sin foto", sinFoto.datosNuevos().get("foto_perfil").asString());
        assertFalse(DetalleAuditoria.completar(otroCambio, Map.of()).datosNuevos().has("foto_perfil"));
    }

    @Test
    void unaTablaSinDescripcionDevuelveNulo() {
        assertNull(DetalleAuditoria.objeto(
                registro("tabla_nueva", OperacionAuditoria.INSERT, "{\"id\": 1}", null, "{\"id\": 1}"), Map.of()));
    }
}
