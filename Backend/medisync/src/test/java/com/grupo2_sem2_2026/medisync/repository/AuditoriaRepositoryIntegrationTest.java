package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.dto.AuditoriaDTO;
import com.grupo2_sem2_2026.medisync.dto.AuditoriaFiltro;
import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import com.grupo2_sem2_2026.medisync.model.OperacionAuditoria;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.TipoActor;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.boot.jdbc.test.autoconfigure.AutoConfigureTestDatabase;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Import;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionTemplate;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;
import org.testcontainers.postgresql.PostgreSQLContainer;
import tools.jackson.databind.ObjectMapper;
import tools.jackson.databind.json.JsonMapper;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.function.Supplier;
import org.springframework.jdbc.core.namedparam.NamedParameterJdbcTemplate;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * Listado de auditoría contra un PostgreSQL real y descartable. Los registros se generan con
 * escrituras reales, que dispara el trigger de la migración V5, y después se fijan las fechas
 * para probar los filtros por día. Si no hay Docker, la clase se omite.
 */
@DataJpaTest(properties = "spring.jpa.hibernate.ddl-auto=validate")
@AutoConfigureTestDatabase(replace = AutoConfigureTestDatabase.Replace.NONE)
@Testcontainers(disabledWithoutDocker = true)
@Transactional(propagation = Propagation.NOT_SUPPORTED)
@Import({AuditoriaRepository.class, AuditoriaRepositoryIntegrationTest.JsonConfig.class})
class AuditoriaRepositoryIntegrationTest {

    @TestConfiguration
    static class JsonConfig {
        @Bean
        ObjectMapper objectMapper() {
            return JsonMapper.builder().build();
        }
    }

    @Container
    static final PostgreSQLContainer POSTGRES = new PostgreSQLContainer("postgres:17-alpine")
            .withInitScript("db/supabase-stub.sql");

    @DynamicPropertySource
    static void datasource(DynamicPropertyRegistry registry) {
        registry.add("spring.datasource.url", POSTGRES::getJdbcUrl);
        registry.add("spring.datasource.username", POSTGRES::getUsername);
        registry.add("spring.datasource.password", POSTGRES::getPassword);
    }

    @Autowired
    private JdbcTemplate jdbc;
    @Autowired
    private PlatformTransactionManager transactionManager;
    @Autowired
    private AuditoriaRepository repositorio;

    private long ana;
    private long beto;
    private long especialidad;
    /** ids de auditoría, en el orden en que se generaron. */
    private List<Long> ids;

    @BeforeEach
    void cargarRegistros() {
        jdbc.execute("truncate public.auditoria, public.usuario, public.especialidad, public.consultorio,"
                + " public.anuncio cascade");
        ana = comoSistema(() -> nuevoAdministrador("39900001", "Ana", "Pérez"));
        beto = comoSistema(() -> nuevoAdministrador("39900002", "Beto", "Gómez"));
        jdbc.update("delete from public.auditoria");

        especialidad = comoUsuario(ana, () -> jdbc.queryForObject(
                "insert into especialidad (nombre, requiere_pase) values ('Cardiología', false) returning id", Long.class));
        comoUsuario(ana, () -> jdbc.update("update especialidad set nombre = 'Cardiología clínica' where id = ?", especialidad));
        comoUsuario(beto, () -> jdbc.update("insert into consultorio (numero, piso) values (1, 1)"));
        comoSistema(() -> jdbc.update("insert into especialidad (nombre, requiere_pase) values ('Neurología', true)"));
        ids = jdbc.queryForList("select id from public.auditoria order by id", Long.class);
        assertEquals(4, ids.size());

        // un registro por día, en hora de Montevideo (UTC-3): 2, 3, 4 y 5 de noviembre a mediodía
        for (int i = 0; i < ids.size(); i++) {
            jdbc.update("update public.auditoria set fecha_registro = ?::timestamptz where id = ?",
                    "2026-11-0" + (i + 2) + "T12:00:00-03:00", ids.get(i));
        }
    }

    @Test
    void sinFiltrosListaTodoDeLoMasRecienteALoMasAntiguoConElDetalleDelActor() {
        Page<AuditoriaDTO> pagina = repositorio.buscar(filtro(null, null, null, null, null, null, null, null),
                PageRequest.of(0, 20));

        assertEquals(4, pagina.getTotalElements());
        assertEquals(List.of(ids.get(3), ids.get(2), ids.get(1), ids.get(0)),
                pagina.getContent().stream().map(AuditoriaDTO::id).toList());

        AuditoriaDTO sistema = pagina.getContent().get(0);
        assertEquals(TipoActor.SISTEMA, sistema.tipoActor());
        assertNull(sistema.usuarioId());
        assertNull(sistema.actorNombre());
        assertEquals("FIXTURE_TEST", sistema.procesoSistema());
        assertEquals("Neurología", sistema.datosNuevos().get("nombre").asString());
        assertNull(sistema.datosAnteriores());

        AuditoriaDTO modificacion = pagina.getContent().get(2);
        assertEquals(OperacionAuditoria.UPDATE, modificacion.operacion());
        assertEquals(TipoActor.USUARIO, modificacion.tipoActor());
        assertEquals(ana, modificacion.usuarioId());
        assertEquals("Ana Pérez", modificacion.actorNombre());
        assertNull(modificacion.procesoSistema());
        assertEquals("public", modificacion.esquema());
        assertEquals("especialidad", modificacion.tabla());
        assertEquals(especialidad, modificacion.filaId().get("id").asLong());
        assertEquals("Cardiología", modificacion.datosAnteriores().get("nombre").asString());
        assertEquals("Cardiología clínica", modificacion.datosNuevos().get("nombre").asString());
        assertEquals(2026, modificacion.fechaRegistro().getYear());
    }

    @Test
    void elOrdenAscendenteInvierteElListado() {
        Page<AuditoriaDTO> pagina = repositorio.buscar(
                filtro(null, null, null, null, null, null, null, DireccionOrden.ASC), PageRequest.of(0, 20));

        assertEquals(ids, pagina.getContent().stream().map(AuditoriaDTO::id).toList());
    }

    @Test
    void cadaFiltroAcotaElResultado() {
        assertEquals(List.of(ids.get(3), ids.get(1), ids.get(0)), idsDe(filtro("especialidad", null, null, null, null, null, null, null)));
        assertEquals(List.of(ids.get(2)), idsDe(filtro("consultorio", null, null, null, null, null, null, null)));
        assertEquals(List.of(ids.get(1)), idsDe(filtro(null, OperacionAuditoria.UPDATE, null, null, null, null, null, null)));
        assertEquals(List.of(ids.get(1), ids.get(0)), idsDe(filtro(null, null, ana, null, null, null, null, null)));
        assertEquals(List.of(ids.get(2)), idsDe(filtro(null, null, beto, null, null, null, null, null)));
        assertEquals(List.of(ids.get(3)), idsDe(filtro(null, null, null, TipoActor.SISTEMA, null, null, null, null)));
        assertEquals(List.of(ids.get(1), ids.get(0)),
                idsDe(filtro("especialidad", null, null, null, especialidad, null, null, null)));
        assertEquals(List.of(), idsDe(filtro("consultorio", null, null, null, especialidad, null, null, null)));
    }

    @Test
    void elTextoDeUsuarioBuscaPorNombreSinTildesOPorCedulaSinPuntos() {
        assertEquals(List.of(ids.get(1), ids.get(0)), idsDe(porUsuario("PEREZ", null)));
        assertEquals(List.of(ids.get(1), ids.get(0)), idsDe(porUsuario("ana pér", null)));
        assertEquals(List.of(ids.get(2)), idsDe(porUsuario("39900002", null)));
        assertEquals(List.of(ids.get(2)), idsDe(porUsuario("3.990.000-2", null)));
        // los comodines de LIKE se buscan literalmente
        assertEquals(List.of(), idsDe(porUsuario("%", null)));
        assertEquals(List.of(), idsDe(porUsuario("Zoe", null)));
    }

    @Test
    void elPerfilFiltraPorElTipoDeUsuarioDelActorYTraeSuCedula() {
        List<AuditoriaDTO> admins = repositorio.buscar(porUsuario(null, Perfil.ADMINISTRADOR),
                PageRequest.of(0, 20)).getContent();
        assertEquals(List.of(ids.get(2), ids.get(1), ids.get(0)), admins.stream().map(AuditoriaDTO::id).toList());
        assertEquals(Perfil.ADMINISTRADOR, admins.getFirst().actorPerfil());
        assertEquals("39900002", admins.getFirst().actorCedula());

        assertEquals(List.of(), idsDe(porUsuario(null, Perfil.PACIENTE)));
        assertEquals(List.of(ids.get(2)), idsDe(porUsuario("gomez", Perfil.ADMINISTRADOR)));
    }

    @Test
    void lasTablasOcultasNoSeListanNiFiltrandoPorEllas() {
        comoUsuario(ana, () -> jdbc.update(
                "insert into notificacion (mensaje, titulo, id_usuario) values ('Hola', 'Aviso', ?)", ana));

        assertEquals(4, repositorio.buscar(filtro(null, null, null, null, null, null, null, null),
                PageRequest.of(0, 20)).getTotalElements());
        assertEquals(List.of(), idsDe(filtro("notificacion", null, null, null, null, null, null, null)));
    }

    @Test
    void traeLaRutaDeLaFotoDelAutorParaFirmarla() {
        comoSistema(() -> jdbc.update("update usuario set ruta_foto_perfil = ? where id = ?", ana + "/foto.jpg", ana));

        AuditoriaDTO deAna = repositorio.buscar(porUsuario("ana", null), PageRequest.of(0, 20)).getContent().getFirst();

        assertEquals(ana + "/foto.jpg", deAna.actorRutaFoto());
        assertNull(deAna.actorUrlFoto());
    }

    @Test
    void lasReferenciasSeResuelvenConNombresSinDatosSensibles() {
        Map<String, Long> ids = comoSistema(() -> {
            long medico = nuevoUsuario("MEDICO", "medico", "40000001", "Ana", "Gómez");
            long paciente = nuevoUsuario("PACIENTE", "paciente", "40000002", "Juan", "Pérez");
            long funcionario = nuevoUsuario("FUNCIONARIO", "funcionario", "40000003", "Marta", "Ruiz");
            long consultorio = jdbc.queryForObject("select id from consultorio where numero = 1", Long.class);
            jdbc.update("insert into medico_especialidad (id_medico, id_especialidad) values (?, ?)", medico, especialidad);
            long turno = jdbc.queryForObject("insert into turno_semanal (dia, hora_inicio, hora_fin, cantidad_cupos,"
                    + " id_medico, id_especialidad, id_consultorio, id_funcionario)"
                    + " values ('MIERCOLES', '08:00', '12:00', 10, ?, ?, ?, ?) returning id",
                    Long.class, medico, especialidad, consultorio, funcionario);
            long reserva = jdbc.queryForObject("insert into reserva_orden (fecha, hora, numero, id_paciente, id_turno)"
                    + " values ('2026-11-18', '10:30', 1, ?, ?) returning id", Long.class, paciente, turno);
            long consulta = jdbc.queryForObject("insert into consulta (motivo, diagnostico, id_reserva)"
                    + " values ('Dolor de pecho', 'Secreto', ?) returning id", Long.class, reserva);
            long pase = jdbc.queryForObject("insert into pase (fecha_validez, id_consulta, id_paciente, id_especialidad)"
                    + " values ('2026-12-20', ?, ?, ?) returning id", Long.class, consulta, paciente, especialidad);
            long anuncio = jdbc.queryForObject("insert into anuncio (titulo, id_funcionario)"
                    + " values ('Cierre por feriado', ?) returning id", Long.class, funcionario);
            return Map.of("paciente", paciente, "consultorio", consultorio, "turno", turno, "reserva", reserva,
                    "consulta", consulta, "pase", pase, "anuncio", anuncio);
        });
        ReferenciasAuditoriaRepository referencias = new ReferenciasAuditoriaRepository(
                new NamedParameterJdbcTemplate(jdbc));

        Map<String, String> etiquetas = referencias.etiquetas(Map.of(
                "usuario", Set.of(ids.get("paciente")),
                "especialidad", Set.of(especialidad),
                "consultorio", Set.of(ids.get("consultorio")),
                "turno", Set.of(ids.get("turno")),
                "reserva", Set.of(ids.get("reserva"), 999_999L),
                "consulta", Set.of(ids.get("consulta")),
                "pase", Set.of(ids.get("pase")),
                "anuncio", Set.of(ids.get("anuncio"))));

        assertEquals("Juan Pérez (CI 40000002)", etiquetas.get("usuario:" + ids.get("paciente")));
        assertEquals("Cardiología clínica", etiquetas.get("especialidad:" + especialidad));
        assertEquals("Consultorio 1 (piso 1)", etiquetas.get("consultorio:" + ids.get("consultorio")));
        assertEquals("Miércoles 08:00–12:00 · Cardiología clínica con Ana Gómez · Consultorio 1",
                etiquetas.get("turno:" + ids.get("turno")));
        assertEquals("18/11/2026 10:30 · Juan Pérez (CI 40000002) · Cardiología clínica con Ana Gómez",
                etiquetas.get("reserva:" + ids.get("reserva")));
        // la consulta solo dice quién, con quién y cuándo: nunca el motivo ni el diagnóstico
        String consulta = etiquetas.get("consulta:" + ids.get("consulta"));
        assertEquals("18/11/2026 · Juan Pérez (CI 40000002) · Cardiología clínica con Ana Gómez", consulta);
        assertEquals("Juan Pérez (CI 40000002) para Cardiología clínica, vence 20/12/2026",
                etiquetas.get("pase:" + ids.get("pase")));
        assertEquals("«Cierre por feriado»", etiquetas.get("anuncio:" + ids.get("anuncio")));
        // una fila que ya no existe no aparece
        assertNull(etiquetas.get("reserva:999999"));
    }

    @Test
    void elRegistroDelPacienteSeAtribuyeAElYLasPruebasNoSeListan() {
        long paciente = comoSistema(() -> nuevoUsuario("PACIENTE", "paciente", "40000009", "Lucía", "Díaz"));
        jdbc.update("delete from public.auditoria where proceso_sistema = 'FIXTURE_TEST' and id not in ("
                + ids.stream().map(String::valueOf).reduce((a, b) -> a + "," + b).orElseThrow() + ")");
        comoProceso("REGISTRO_PACIENTE",
                () -> jdbc.update("update paciente set registrado = true where id = ?", paciente));
        comoProceso("PRUEBA_RECORDATORIOS",
                () -> jdbc.update("update especialidad set nombre = 'Prueba' where id = ?", especialidad));

        List<AuditoriaDTO> todos = repositorio.buscar(filtro(null, null, null, null, null, null, null, null),
                PageRequest.of(0, 50)).getContent();
        assertTrue(todos.stream().noneMatch(r -> "PRUEBA_RECORDATORIOS".equals(r.procesoSistema())));

        AuditoriaDTO registro = todos.stream()
                .filter(r -> "REGISTRO_PACIENTE".equals(r.procesoSistema())).findFirst().orElseThrow();
        assertEquals(TipoActor.USUARIO, registro.tipoActor());
        assertEquals(paciente, registro.usuarioId());
        assertEquals("Lucía Díaz", registro.actorNombre());
        assertEquals(Perfil.PACIENTE, registro.actorPerfil());

        // filtra como acción de la persona, no del sistema
        assertEquals(List.of(registro.id()), idsDe(porUsuario("lucia", Perfil.PACIENTE)));
        assertEquals(List.of(registro.id()), idsDe(filtro(null, null, paciente, null, null, null, null, null)));
        assertTrue(idsDe(filtro(null, null, null, TipoActor.SISTEMA, null, null, null, null))
                .stream().noneMatch(id -> id.equals(registro.id())));
        assertTrue(idsDe(filtro(null, null, null, TipoActor.USUARIO, null, null, null, null)).contains(registro.id()));
    }

    @Test
    void usuarioYPerfilDeUnaMismaOperacionSeListanComoUnaSolaAccion() {
        jdbc.update("delete from public.auditoria");
        // alta: usuario + paciente en una transacción
        long paciente = comoUsuario(ana, () -> nuevoUsuario("PACIENTE", "paciente", "40000010", "Pía", "Luna"));
        // modificación de los dos en una transacción
        comoUsuario(ana, () -> {
            jdbc.update("update usuario set telefono = '099' where id = ?", paciente);
            jdbc.update("update paciente set notificaciones_email = false where id = ?", paciente);
        });
        // modificación solo del usuario: queda sola
        comoUsuario(ana, () -> jdbc.update("update usuario set domicilio = 'Av. Italia' where id = ?", paciente));

        List<AuditoriaDTO> registros = repositorio.buscar(filtro(null, null, null, null, null, null, null, DireccionOrden.ASC),
                PageRequest.of(0, 20)).getContent();

        assertEquals(List.of("paciente", "paciente", "usuario"), registros.stream().map(AuditoriaDTO::tabla).toList());
        assertEquals(OperacionAuditoria.INSERT, registros.get(0).operacion());
        AuditoriaDTO conjunta = registros.get(1);
        assertEquals("099", conjunta.datosNuevos().get("telefono").asString());
        assertEquals(false, conjunta.datosNuevos().get("notificaciones_email").asBoolean());
        assertTrue(conjunta.datosAnteriores().get("notificaciones_email").asBoolean());
        assertEquals(3, repositorio.buscar(filtro(null, null, null, null, null, null, null, null),
                PageRequest.of(0, 20)).getTotalElements());
    }

    @Test
    void lasImagenesDeUnAnuncioSeSumanASuAccion() {
        long funcionario = comoSistema(() -> nuevoUsuario("FUNCIONARIO", "funcionario", "40000020", "Eva", "Paz"));
        jdbc.update("delete from public.auditoria");
        // publicar con 2 imágenes: una transacción
        long anuncio = comoUsuario(ana, () -> {
            long id = jdbc.queryForObject("insert into anuncio (titulo, id_funcionario) values ('Feria', ?) returning id",
                    Long.class, funcionario);
            jdbc.update("insert into anuncio_imagen (id_anuncio, ruta_imagen) values (?, 'a.jpg'), (?, 'b.jpg')", id, id);
            return id;
        });
        // cambiar solo las imágenes: quitar una y agregar otra
        comoUsuario(ana, () -> {
            jdbc.update("delete from anuncio_imagen where id_anuncio = ? and ruta_imagen = 'a.jpg'", anuncio);
            jdbc.update("insert into anuncio_imagen (id_anuncio, ruta_imagen) values (?, 'c.jpg')", anuncio);
        });

        List<AuditoriaDTO> registros = repositorio.buscar(filtro(null, null, null, null, null, null, null, DireccionOrden.ASC),
                PageRequest.of(0, 20)).getContent();

        assertEquals(List.of("anuncio", "anuncio_imagen"), registros.stream().map(AuditoriaDTO::tabla).toList());
        assertEquals(2, registros.get(0).imagenesAgregadas());
        assertEquals(0, registros.get(0).imagenesQuitadas());
        assertEquals(1, registros.get(1).imagenesAgregadas());
        assertEquals(1, registros.get(1).imagenesQuitadas());
        assertEquals(2, repositorio.buscar(filtro(null, null, null, null, null, null, null, null),
                PageRequest.of(0, 20)).getTotalElements());
    }

    @Test
    void losFiltrosSeCombinan() {
        assertEquals(List.of(ids.get(0)),
                idsDe(filtro("especialidad", OperacionAuditoria.INSERT, ana, TipoActor.USUARIO, null, null, null, null)));
        assertEquals(List.of(),
                idsDe(filtro("especialidad", OperacionAuditoria.DELETE, ana, null, null, null, null, null)));
    }

    @Test
    void lasFechasSonDiasInclusivosEnHoraDeMontevideo() {
        LocalDate tres = LocalDate.of(2026, 11, 3);
        LocalDate cuatro = LocalDate.of(2026, 11, 4);

        assertEquals(List.of(ids.get(2), ids.get(1)), idsDe(filtro(null, null, null, null, null, tres, cuatro, null)));
        assertEquals(List.of(ids.get(1)), idsDe(filtro(null, null, null, null, null, tres, tres, null)));
        assertEquals(List.of(ids.get(3), ids.get(2)), idsDe(filtro(null, null, null, null, null, cuatro, null, null)));
        assertEquals(List.of(ids.get(1), ids.get(0)), idsDe(filtro(null, null, null, null, null, null, tres, null)));
    }

    @Test
    void unRegistroCercaDeMedianocheSeAsignaAlDiaLocalYNoAlDeUtc() {
        // 23:30 del 3 de noviembre en Montevideo ya es el 4 en UTC
        jdbc.update("update public.auditoria set fecha_registro = '2026-11-03T23:30:00-03:00'::timestamptz where id = ?", ids.get(1));

        LocalDate tres = LocalDate.of(2026, 11, 3);
        assertEquals(List.of(ids.get(1)), idsDe(filtro(null, null, null, null, null, tres, tres, null)));
    }

    @Test
    void paginaYCuentaElTotalDelFiltro() {
        Page<AuditoriaDTO> segunda = repositorio.buscar(filtro(null, null, null, null, null, null, null, null),
                PageRequest.of(1, 3));

        assertEquals(4, segunda.getTotalElements());
        assertEquals(List.of(ids.get(0)), segunda.getContent().stream().map(AuditoriaDTO::id).toList());
        assertEquals(1, segunda.getNumber());
        assertEquals(3, segunda.getSize());
    }

    @Test
    void siElActorSeBorraSeConservaSuIdPeroNoSuNombre() {
        comoUsuario(ana, () -> jdbc.update("delete from administrador where id = ?", beto));
        comoUsuario(ana, () -> jdbc.update("delete from usuario where id = ?", beto));

        List<AuditoriaDTO> deBeto = repositorio.buscar(filtro("consultorio", null, beto, null, null, null, null, null),
                PageRequest.of(0, 20)).getContent();

        assertEquals(1, deBeto.size());
        assertEquals(beto, deBeto.getFirst().usuarioId());
        assertNull(deBeto.getFirst().actorNombre());
        assertEquals(TipoActor.USUARIO, deBeto.getFirst().tipoActor());
    }

    @Test
    void unTextoMaliciosoEnLaTablaSeEnlazaComoParametroYNoEncuentraNada() {
        Page<AuditoriaDTO> pagina = repositorio.buscar(
                filtro("x' or '1'='1", null, null, null, null, null, null, null), PageRequest.of(0, 20));

        assertTrue(pagina.isEmpty());
        assertEquals(4, jdbc.queryForObject("select count(*) from public.auditoria", Integer.class));
    }

    // ------------------------------------------------------------ utilidades

    private static AuditoriaFiltro filtro(String tabla, OperacionAuditoria operacion, Long usuarioId,
                                          TipoActor tipoActor, Long filaId, LocalDate desde, LocalDate hasta,
                                          DireccionOrden orden) {
        return new AuditoriaFiltro(tabla, operacion, usuarioId, tipoActor, filaId, desde, hasta, orden);
    }

    private static AuditoriaFiltro porUsuario(String usuario, Perfil perfil) {
        return new AuditoriaFiltro(null, null, null, null, null, null, null, null, usuario, perfil);
    }

    private List<Long> idsDe(AuditoriaFiltro filtro) {
        return repositorio.buscar(filtro, PageRequest.of(0, 20)).getContent().stream().map(AuditoriaDTO::id).toList();
    }

    private long nuevoAdministrador(String ci, String nombre, String apellido) {
        long id = jdbc.queryForObject("insert into usuario (ci, nombre, apellido, email, tipo) "
                + "values (?, ?, ?, ?, 'ADMINISTRADOR') returning id", Long.class, ci, nombre, apellido, ci + "@test.local");
        jdbc.update("insert into administrador (id) values (?)", id);
        return id;
    }

    private long nuevoUsuario(String tipo, String subtabla, String ci, String nombre, String apellido) {
        long id = jdbc.queryForObject("insert into usuario (ci, nombre, apellido, email, tipo) "
                + "values (?, ?, ?, ?, ?) returning id", Long.class, ci, nombre, apellido, ci + "@test.local", tipo);
        jdbc.update("insert into " + subtabla + " (id) values (?)", id);
        return id;
    }

    private void comoProceso(String proceso, Runnable cuerpo) {
        new TransactionTemplate(transactionManager).executeWithoutResult(estado -> {
            jdbc.queryForObject("select set_config('app.actor_sistema', ?, true)", String.class, proceso);
            cuerpo.run();
        });
    }

    private <T> T comoSistema(Supplier<T> cuerpo) {
        return new TransactionTemplate(transactionManager).execute(estado -> {
            jdbc.queryForObject("select set_config('app.actor_sistema', 'FIXTURE_TEST', true)", String.class);
            return cuerpo.get();
        });
    }

    private void comoSistema(Runnable cuerpo) {
        comoSistema(() -> {
            cuerpo.run();
            return null;
        });
    }

    private <T> T comoUsuario(long usuarioId, Supplier<T> cuerpo) {
        return new TransactionTemplate(transactionManager).execute(estado -> {
            jdbc.queryForObject("select set_config('app.usuario_id', ?, true)", String.class, String.valueOf(usuarioId));
            return cuerpo.get();
        });
    }

    private void comoUsuario(long usuarioId, Runnable cuerpo) {
        comoUsuario(usuarioId, () -> {
            cuerpo.run();
            return null;
        });
    }
}
