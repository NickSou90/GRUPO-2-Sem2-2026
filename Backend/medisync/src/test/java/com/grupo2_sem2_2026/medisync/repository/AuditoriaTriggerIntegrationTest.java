package com.grupo2_sem2_2026.medisync.repository;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.boot.jdbc.test.autoconfigure.AutoConfigureTestDatabase;
import org.springframework.dao.DataAccessException;
import org.springframework.dao.DataIntegrityViolationException;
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

import java.sql.SQLException;
import java.util.List;
import java.util.Map;
import java.util.function.Supplier;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * Auditoría (migración V5) contra un PostgreSQL real y descartable: el trigger
 * {@code public.auditar_cambio()} registra quién hizo cada INSERT, UPDATE y DELETE a partir del
 * contexto {@code app.usuario_id} / {@code app.actor_sistema} de la transacción.
 *
 * <p>Las pruebas confirman cada transacción de verdad (sin el rollback automático de
 * {@code @DataJpaTest}) y fijan el pool en una sola conexión, para comprobar que el contexto no
 * sobrevive en una conexión reutilizada. Si no hay Docker, la clase se omite.</p>
 */
@DataJpaTest(properties = {
        "spring.jpa.hibernate.ddl-auto=validate",
        "spring.datasource.hikari.maximum-pool-size=1"
})
@AutoConfigureTestDatabase(replace = AutoConfigureTestDatabase.Replace.NONE)
@Testcontainers(disabledWithoutDocker = true)
@Transactional(propagation = Propagation.NOT_SUPPORTED)
class AuditoriaTriggerIntegrationTest {

    @Container
    static final PostgreSQLContainer POSTGRES = new PostgreSQLContainer("postgres:17-alpine")
            .withInitScript("db/supabase-stub.sql");

    @DynamicPropertySource
    static void datasource(DynamicPropertyRegistry registry) {
        registry.add("spring.datasource.url", POSTGRES::getJdbcUrl);
        registry.add("spring.datasource.username", POSTGRES::getUsername);
        registry.add("spring.datasource.password", POSTGRES::getPassword);
        // Flyway usa conexiones propias: el pool de la aplicación (una sola conexión) queda para las pruebas
        registry.add("spring.flyway.url", POSTGRES::getJdbcUrl);
        registry.add("spring.flyway.user", POSTGRES::getUsername);
        registry.add("spring.flyway.password", POSTGRES::getPassword);
    }

    private static final String SQL_ESPECIALIDAD =
            "insert into especialidad (nombre, requiere_pase) values (?, false) returning id";

    @Autowired
    private JdbcTemplate jdbc;
    @Autowired
    private PlatformTransactionManager transactionManager;

    private TransactionTemplate tx;
    private long actor;
    private long otroActor;

    @BeforeEach
    void prepararDatos() {
        tx = new TransactionTemplate(transactionManager);
        // TRUNCATE no dispara los triggers por fila
        jdbc.execute("truncate public.auditoria, public.usuario, public.especialidad, public.consultorio cascade");
        actor = nuevoUsuario("39900001", "ADMINISTRADOR");
        otroActor = nuevoUsuario("39900002", "ADMINISTRADOR");
        jdbc.update("delete from public.auditoria");
    }

    // ------------------------------------------------------------- atribución

    @Test
    void insertRegistraOperacionTablaFilaActorYValorNuevo() {
        long id = comoUsuario(actor, () -> jdbc.queryForObject(SQL_ESPECIALIDAD, Long.class, "Cardiología"));

        Map<String, Object> fila = unicaFilaDeAuditoria();
        assertEquals("public", fila.get("esquema"));
        assertEquals("especialidad", fila.get("tabla"));
        assertEquals("INSERT", fila.get("operacion"));
        assertEquals("{\"id\": " + id + "}", fila.get("fila_id").toString());
        assertEquals("USUARIO", fila.get("tipo_actor"));
        assertEquals(actor, fila.get("usuario_id"));
        assertEquals(actor, fila.get("usuario_id_original"));
        assertNull(fila.get("proceso_sistema"));
        assertNull(fila.get("datos_anteriores"));
        assertEquals("Cardiología", jsonDe(fila, "datos_nuevos", "nombre"));
        assertNotNull(fila.get("fecha_registro"));
    }

    @Test
    void updateRegistraActorValorAnteriorYNuevo() {
        long id = comoUsuario(actor, () -> jdbc.queryForObject(SQL_ESPECIALIDAD, Long.class, "Cardiología"));
        jdbc.update("delete from public.auditoria");

        comoUsuario(otroActor, () -> jdbc.update("update especialidad set nombre = 'Cardiología clínica' where id = ?", id));

        Map<String, Object> fila = unicaFilaDeAuditoria();
        assertEquals("UPDATE", fila.get("operacion"));
        assertEquals(otroActor, fila.get("usuario_id"));
        assertEquals("Cardiología", jsonDe(fila, "datos_anteriores", "nombre"));
        assertEquals("Cardiología clínica", jsonDe(fila, "datos_nuevos", "nombre"));
        assertEquals("{\"id\": " + id + "}", fila.get("fila_id").toString());
    }

    @Test
    void deleteRegistraActorValorAnteriorYFilaAfectada() {
        long id = comoUsuario(actor, () -> jdbc.queryForObject(SQL_ESPECIALIDAD, Long.class, "Cardiología"));
        jdbc.update("delete from public.auditoria");

        comoUsuario(otroActor, () -> jdbc.update("delete from especialidad where id = ?", id));

        Map<String, Object> fila = unicaFilaDeAuditoria();
        assertEquals("DELETE", fila.get("operacion"));
        assertEquals(otroActor, fila.get("usuario_id"));
        assertEquals("Cardiología", jsonDe(fila, "datos_anteriores", "nombre"));
        assertNull(fila.get("datos_nuevos"));
        assertEquals("{\"id\": " + id + "}", fila.get("fila_id").toString());
    }

    @Test
    void variasEscriturasDeUnaTransaccionQuedanConElMismoActor() {
        comoUsuario(actor, () -> {
            long a = jdbc.queryForObject(SQL_ESPECIALIDAD, Long.class, "Neurología");
            jdbc.queryForObject(SQL_ESPECIALIDAD, Long.class, "Pediatría");
            jdbc.update("update especialidad set descripcion = 'x' where id = ?", a);
            jdbc.update("insert into consultorio (numero, piso) values (1, 1)");
        });

        List<Map<String, Object>> filas = jdbc.queryForList("select * from public.auditoria order by id");
        assertEquals(4, filas.size());
        assertTrue(filas.stream().allMatch(f -> actor == (Long) f.get("usuario_id")));
        assertEquals(List.of("especialidad", "especialidad", "especialidad", "consultorio"),
                filas.stream().map(f -> f.get("tabla")).toList());
    }

    @Test
    void clavePrimariaCompuestaYTablaDeOtroEsquemaSeRegistranSinSuponerLaColumna() {
        long medico = nuevoUsuario("39900003", "MEDICO");
        jdbc.update("delete from public.auditoria");
        comoUsuario(actor, () -> {
            jdbc.update("insert into medico (id) values (?)", medico);
            long esp = jdbc.queryForObject(SQL_ESPECIALIDAD, Long.class, "Oncología");
            jdbc.update("insert into medico_especialidad (id_medico, id_especialidad) values (?, ?)", medico, esp);
        });

        Map<String, Object> fila = jdbc.queryForMap(
                "select * from public.auditoria where tabla = 'medico_especialidad'");
        assertEquals(medico, Long.parseLong(jsonDe(fila, "fila_id", "id_medico")));
        assertNotNull(jsonDe(fila, "fila_id", "id_especialidad"));

        // tabla nueva en otro esquema, con los pasos documentados en V5 y una columna omitida
        jdbc.execute("create schema if not exists prueba_auditoria");
        jdbc.execute("create table if not exists prueba_auditoria.cosa ("
                + "codigo text primary key, visible text, secreto text)");
        jdbc.execute("drop trigger if exists trg_auditoria on prueba_auditoria.cosa");
        jdbc.execute("create trigger trg_auditoria after insert or update or delete on prueba_auditoria.cosa "
                + "for each row execute function public.auditar_cambio('secreto')");
        comoUsuario(actor, () -> jdbc.update(
                "insert into prueba_auditoria.cosa values ('c-1', 'a la vista', 'clave')"));

        Map<String, Object> cosa = jdbc.queryForMap("select * from public.auditoria where esquema = 'prueba_auditoria'");
        assertEquals("{\"codigo\": \"c-1\"}", cosa.get("fila_id").toString());
        assertEquals("a la vista", jsonDe(cosa, "datos_nuevos", "visible"));
        assertNull(jsonDe(cosa, "datos_nuevos", "secreto"));
    }

    @Test
    void laCascadaDeUnaBajaFisicaSeAtribuyeAlActorQueLaInicio() {
        long paciente = nuevoUsuario("39900004", "PACIENTE");
        comoSistema("PRUEBA", () -> jdbc.update("insert into paciente (id) values (?)", paciente));
        jdbc.update("delete from public.auditoria");

        comoUsuario(otroActor, () -> jdbc.update("delete from usuario where id = ?", paciente));

        List<Map<String, Object>> filas = jdbc.queryForList("select * from public.auditoria order by id");
        assertEquals(List.of("paciente", "usuario"), filas.stream().map(f -> f.get("tabla")).sorted().toList());
        assertTrue(filas.stream().allMatch(f -> "DELETE".equals(f.get("operacion"))
                && otroActor == (Long) f.get("usuario_id")));
    }

    @Test
    void consultaOmiteLosDatosClinicosYTodasLasTablasDeNegocioTienenElTrigger() {
        String argumentos = jdbc.queryForObject("select encode(t.tgargs, 'escape') from pg_trigger t "
                + "where t.tgrelid = 'public.consulta'::regclass and t.tgname = 'trg_auditoria'", String.class);
        for (String columna : List.of("motivo", "diagnostico", "tratamiento", "instrucciones_seguimiento", "otros_datos")) {
            assertTrue(argumentos.contains(columna), "consulta debe omitir " + columna);
        }

        List<String> sinTrigger = jdbc.queryForList("select c.relname from pg_class c "
                + "join pg_namespace n on n.oid = c.relnamespace "
                + "where n.nspname = 'public' and c.relkind in ('r', 'p') "
                // acceso_historia_clinica (V19) es un registro en sí, como auditoria
                + "and c.relname not in ('auditoria', 'acceso_historia_clinica', 'flyway_schema_history') "
                + "and not exists (select 1 from pg_trigger t where t.tgrelid = c.oid and t.tgname = 'trg_auditoria') "
                + "order by 1", String.class);
        assertEquals(List.of(), sinTrigger, "tablas de public sin trigger de auditoría (ver V5)");
        assertEquals(0, jdbc.queryForObject("select count(*) from pg_trigger "
                + "where tgrelid = 'public.auditoria'::regclass and not tgisinternal", Integer.class));
    }

    @Test
    void antecedentesNoCopianElNombreDeLaEnfermedadOAlergia() {
        long paciente = nuevoUsuario("39900005", "PACIENTE");
        comoSistema("PRUEBA", () -> jdbc.update("insert into paciente (id) values (?)", paciente));
        jdbc.update("delete from public.auditoria");

        long id = comoUsuario(actor, () -> jdbc.queryForObject("insert into antecedente_paciente "
                + "(id_paciente, tipo, nombre) values (?, 'ENFERMEDAD', 'Diabetes') returning id", Long.class, paciente));
        comoUsuario(actor, () -> jdbc.update("update antecedente_paciente set nombre = 'Diabetes tipo 2' where id = ?", id));
        comoUsuario(actor, () -> jdbc.update("delete from antecedente_paciente where id = ?", id));

        List<Map<String, Object>> filas = jdbc.queryForList("select * from public.auditoria order by id");
        assertEquals(List.of("INSERT", "UPDATE", "DELETE"), filas.stream().map(f -> f.get("operacion")).toList());
        for (Map<String, Object> fila : filas) {
            assertEquals("antecedente_paciente", fila.get("tabla"));
            assertEquals(actor, fila.get("usuario_id"));
            for (String columna : List.of("datos_anteriores", "datos_nuevos")) {
                if (fila.get(columna) != null) {
                    assertNull(jsonDe(fila, columna, "nombre"), "la auditoría no debe guardar el antecedente");
                }
            }
        }
        assertEquals("ENFERMEDAD", jsonDe(filas.get(0), "datos_nuevos", "tipo"));
        assertEquals(paciente, Long.parseLong(jsonDe(filas.get(0), "datos_nuevos", "id_paciente")));
    }

    // ------------------------------------------------- conexión reutilizada

    @Test
    void unaTransaccionPosteriorEnLaMismaConexionNoHeredaElActor() {
        Integer pidPrimera = comoUsuario(actor, () -> {
            jdbc.queryForObject(SQL_ESPECIALIDAD, Long.class, "Cardiología");
            return jdbc.queryForObject("select pg_backend_pid()", Integer.class);
        });

        Object[] segunda = tx.execute(estado -> new Object[] {
                jdbc.queryForObject("select pg_backend_pid()", Integer.class),
                jdbc.queryForObject("select coalesce(current_setting('app.usuario_id', true), '')", String.class)
        });
        assertEquals(pidPrimera, segunda[0], "el pool de una conexión debe reutilizarla");
        assertEquals("", segunda[1]);

        DataAccessException rechazo = assertThrows(DataAccessException.class,
                () -> tx.executeWithoutResult(estado -> jdbc.queryForObject(SQL_ESPECIALIDAD, Long.class, "Neurología")));
        assertEquals("28000", sqlState(rechazo));
        assertEquals(1, cuenta("especialidad"));
    }

    @Test
    void elContextoDeSistemaTampocoSobreviveALaTransaccion() {
        comoSistema("RECORDATORIOS", () -> jdbc.queryForObject(SQL_ESPECIALIDAD, Long.class, "Cardiología"));

        assertThrows(DataAccessException.class,
                () -> tx.executeWithoutResult(estado -> jdbc.queryForObject(SQL_ESPECIALIDAD, Long.class, "Neurología")));
    }

    // -------------------------------------------------------- actor ausente

    @Test
    void sinActorSeRechazaLaEscrituraYNoQuedaNadaGuardado() {
        DataAccessException rechazo = assertThrows(DataAccessException.class,
                () -> tx.executeWithoutResult(estado -> jdbc.queryForObject(SQL_ESPECIALIDAD, Long.class, "Cardiología")));

        assertEquals("28000", sqlState(rechazo));
        assertEquals(0, cuenta("especialidad"));
        assertEquals(0, cuenta("auditoria"));
    }

    @Test
    void elContextoVacioOEnBlancoCuentaComoActorAusente() {
        for (String valor : List.of("", "   ")) {
            assertThrows(DataAccessException.class, () -> tx.executeWithoutResult(estado -> {
                jdbc.queryForObject("select set_config('app.usuario_id', ?, true)", String.class, valor);
                jdbc.queryForObject(SQL_ESPECIALIDAD, Long.class, "Cardiología");
            }));
        }
        assertEquals(0, cuenta("especialidad"));
    }

    @Test
    void elActorDeSistemaSeRegistraDiferenciadoYSinUsuario() {
        comoSistema("RECORDATORIOS", () -> jdbc.queryForObject(SQL_ESPECIALIDAD, Long.class, "Cardiología"));

        Map<String, Object> fila = unicaFilaDeAuditoria();
        assertEquals("SISTEMA", fila.get("tipo_actor"));
        assertNull(fila.get("usuario_id"));
        assertNull(fila.get("usuario_id_original"));
        assertEquals("RECORDATORIOS", fila.get("proceso_sistema"));
    }

    @Test
    void usuarioYSistemaALaVezEsUnContextoAmbiguoYSeRechaza() {
        DataAccessException rechazo = assertThrows(DataAccessException.class, () -> tx.executeWithoutResult(estado -> {
            establecer("app.usuario_id", String.valueOf(actor));
            establecer("app.actor_sistema", "RECORDATORIOS");
            jdbc.queryForObject(SQL_ESPECIALIDAD, Long.class, "Cardiología");
        }));

        assertEquals("22023", sqlState(rechazo));
        assertEquals(0, cuenta("especialidad"));
    }

    // ------------------------------------------------ actor inválido y errores

    @Test
    void unActorInvalidoHaceFallarLaOperacionSinRegistroParcial() {
        for (String invalido : List.of("abc", "0", "-5", "12.5", "7 or 1=1", "1; drop table usuario",
                "1234567890123456789012")) {
            DataAccessException rechazo = assertThrows(DataAccessException.class,
                    () -> comoUsuario(invalido, () -> jdbc.queryForObject(SQL_ESPECIALIDAD, Long.class, "Cardiología")),
                    "debe rechazar el actor '" + invalido + "'");
            assertEquals("22023", sqlState(rechazo));
        }

        assertEquals(0, cuenta("especialidad"));
        assertEquals(0, cuenta("auditoria"));
        assertEquals(2, cuenta("usuario"));
    }

    @Test
    void unFalloDelTriggerRevierteLaTransaccionDeNegocioCompleta() {
        long inexistente = actor + otroActor + 1000;

        // actor numérico sin fila en usuario: la FK del registro de auditoría falla dentro del trigger
        assertThrows(DataIntegrityViolationException.class, () -> comoUsuario(actor, () -> {
            jdbc.queryForObject(SQL_ESPECIALIDAD, Long.class, "Cardiología");
            establecer("app.usuario_id", String.valueOf(inexistente));
            jdbc.queryForObject(SQL_ESPECIALIDAD, Long.class, "Neurología");
        }));

        assertEquals(0, cuenta("especialidad"), "la primera escritura, ya auditada, también se revierte");
        assertEquals(0, cuenta("auditoria"));
    }

    // ------------------------------------------- FK del actor y política de borrado

    @Test
    void borrarAlActorConservaLaAuditoriaConSuIdOriginalYSinImpedirLaBaja() {
        comoUsuario(otroActor, () -> jdbc.queryForObject(SQL_ESPECIALIDAD, Long.class, "Cardiología"));

        comoUsuario(actor, () -> jdbc.update("delete from usuario where id = ?", otroActor));

        Map<String, Object> deLaEspecialidad = jdbc.queryForMap(
                "select * from public.auditoria where tabla = 'especialidad'");
        assertNull(deLaEspecialidad.get("usuario_id"), "ON DELETE SET NULL");
        assertEquals(otroActor, deLaEspecialidad.get("usuario_id_original"));
        assertEquals("USUARIO", deLaEspecialidad.get("tipo_actor"));
        assertEquals(0, cuenta("usuario where id = " + otroActor));
    }

    @Test
    void laTablaDeAuditoriaExigeUsuarioExistenteYActorCoherente() {
        assertThrows(DataIntegrityViolationException.class, () -> jdbc.update(
                "insert into public.auditoria (esquema, tabla, operacion, fila_id, tipo_actor, usuario_id, usuario_id_original, datos_nuevos) "
                        + "values ('public', 'x', 'INSERT', '{}', 'USUARIO', 987654, 987654, '{}')"));
        assertThrows(DataIntegrityViolationException.class, () -> jdbc.update(
                "insert into public.auditoria (esquema, tabla, operacion, fila_id, tipo_actor, usuario_id_original, datos_nuevos) "
                        + "values ('public', 'x', 'INSERT', '{}', 'USUARIO', null, '{}')"));
        assertThrows(DataIntegrityViolationException.class, () -> jdbc.update(
                "insert into public.auditoria (esquema, tabla, operacion, fila_id, tipo_actor, usuario_id, usuario_id_original, proceso_sistema, datos_nuevos) "
                        + "values ('public', 'x', 'INSERT', '{}', 'SISTEMA', " + actor + ", " + actor + ", 'P', '{}')"));
        assertThrows(DataIntegrityViolationException.class, () -> jdbc.update(
                "insert into public.auditoria (esquema, tabla, operacion, fila_id, tipo_actor, proceso_sistema, datos_nuevos) "
                        + "values ('public', 'x', 'TRUNCATE', '{}', 'SISTEMA', 'P', '{}')"));
    }

    // ------------------------------------------ sin recursión ni duplicados

    @Test
    void unaModificacionGeneraUnSoloRegistroYNuncaAuditaLaTablaDeAuditoria() {
        comoUsuario(actor, () -> jdbc.queryForObject(SQL_ESPECIALIDAD, Long.class, "Cardiología"));

        assertEquals(1, cuenta("auditoria"));
        assertEquals(0, cuenta("auditoria where tabla = 'auditoria'"));
    }

    @Test
    void unUpdateQueNoCambiaNingunValorNoSeRegistra() {
        long id = comoUsuario(actor, () -> jdbc.queryForObject(SQL_ESPECIALIDAD, Long.class, "Cardiología"));
        jdbc.update("delete from public.auditoria");

        comoUsuario(actor, () -> jdbc.update("update especialidad set nombre = nombre where id = ?", id));

        assertEquals(0, cuenta("auditoria"));
    }

    // ------------------------------------------------------------ utilidades

    private long nuevoUsuario(String ci, String tipo) {
        return comoSistema("FIXTURE_TEST", () -> {
            long id = jdbc.queryForObject("insert into usuario (ci, nombre, apellido, email, tipo) "
                    + "values (?, 'N', 'A', ?, ?) returning id", Long.class, ci, ci + "@test.local", tipo);
            if ("ADMINISTRADOR".equals(tipo)) {
                jdbc.update("insert into administrador (id) values (?)", id);
            }
            return id;
        });
    }

    private <T> T comoUsuario(long usuarioId, Supplier<T> cuerpo) {
        return comoUsuario(String.valueOf(usuarioId), cuerpo);
    }

    private <T> T comoUsuario(String usuarioId, Supplier<T> cuerpo) {
        return tx.execute(estado -> {
            establecer("app.usuario_id", usuarioId);
            return cuerpo.get();
        });
    }

    private void comoUsuario(long usuarioId, Runnable cuerpo) {
        comoUsuario(usuarioId, () -> {
            cuerpo.run();
            return null;
        });
    }

    private <T> T comoSistema(String proceso, Supplier<T> cuerpo) {
        return tx.execute(estado -> {
            establecer("app.actor_sistema", proceso);
            return cuerpo.get();
        });
    }

    private void comoSistema(String proceso, Runnable cuerpo) {
        comoSistema(proceso, () -> {
            cuerpo.run();
            return null;
        });
    }

    private void establecer(String clave, String valor) {
        jdbc.queryForObject("select set_config(?, ?, true)", String.class, clave, valor);
    }

    private static String sqlState(Throwable error) {
        Throwable causa = error;
        while (causa != null && !(causa instanceof SQLException)) {
            causa = causa.getCause();
        }
        assertNotNull(causa, "la causa debe ser un error de PostgreSQL");
        return ((SQLException) causa).getSQLState();
    }

    private int cuenta(String desdeDonde) {
        return jdbc.queryForObject("select count(*) from public." + desdeDonde, Integer.class);
    }

    private Map<String, Object> unicaFilaDeAuditoria() {
        List<Map<String, Object>> filas = jdbc.queryForList("select * from public.auditoria");
        assertEquals(1, filas.size(), "se esperaba un solo registro de auditoría: " + filas);
        return filas.getFirst();
    }

    private String jsonDe(Map<String, Object> fila, String columna, String clave) {
        Object json = fila.get(columna);
        assertNotNull(json, columna);
        return jdbc.queryForObject("select (?::jsonb) ->> ?", String.class, json.toString(), clave);
    }

}
