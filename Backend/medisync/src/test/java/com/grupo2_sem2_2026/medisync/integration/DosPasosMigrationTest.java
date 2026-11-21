package com.grupo2_sem2_2026.medisync.integration;

import io.zonky.test.db.postgres.embedded.EmbeddedPostgres;
import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.Test;
import org.springframework.core.io.ClassPathResource;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DataSourceTransactionManager;
import org.springframework.jdbc.datasource.init.ResourceDatabasePopulator;
import org.springframework.transaction.support.TransactionTemplate;

import java.util.List;
import java.util.Map;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * V13 (verificación en dos pasos) sobre un PostgreSQL embebido: columna en usuario,
 * tablas con auditoría sin el hash del código, restricciones, borrado en cascada y la
 * limpieza de sesiones cerradas de SesionDosPasosRepository contra auth.sessions.
 */
class DosPasosMigrationTest {

    @Test
    void v13CreaLasTablasDeLaVerificacionEnDosPasos() throws Exception {
        try (EmbeddedPostgres base = EmbeddedPostgres.builder().setPort(0).start()) {
            var datasource = base.getPostgresDatabase();
            new ResourceDatabasePopulator(new ClassPathResource("db/supabase-stub.sql")).execute(datasource);
            JdbcTemplate jdbc = new JdbcTemplate(datasource);
            // auth.sessions la administra Supabase; el stub común no la trae
            jdbc.execute("create table auth.sessions (id uuid primary key)");
            Flyway.configure().dataSource(datasource).load().migrate();
            var transaccion = new TransactionTemplate(new DataSourceTransactionManager(datasource));

            UUID abierta = UUID.randomUUID();
            UUID cerrada = UUID.randomUUID();
            jdbc.update("insert into auth.sessions (id) values (?)", abierta);

            Long usuario = transaccion.execute(estado -> {
                actor(jdbc);
                Long id = jdbc.queryForObject("""
                        insert into usuario (ci, nombre, apellido, email, tipo)
                        values ('39990201', 'Ana', 'Prueba', 'ana@pruebas.medisync.uy', 'FUNCIONARIO') returning id
                        """, Long.class);
                jdbc.update("""
                        insert into codigo_dos_pasos (id_usuario, proposito, codigo_hash, vence_en)
                        values (?, 'LOGIN', 'hash-secreto', now() + interval '10 minutes')
                        """, id);
                jdbc.update("insert into sesion_dos_pasos (id_sesion, id_usuario) values (?, ?)", abierta, id);
                jdbc.update("insert into sesion_dos_pasos (id_sesion, id_usuario) values (?, ?)", cerrada, id);
                return id;
            });

            assertFalse(jdbc.queryForObject("select dos_pasos_activo from usuario where id = ?",
                    Boolean.class, usuario));

            Map<String, Object> auditado = jdbc.queryForMap("""
                    select datos_nuevos::text as datos, proceso_sistema from auditoria
                    where tabla = 'codigo_dos_pasos' and operacion = 'INSERT'
                    """);
            assertFalse(auditado.get("datos").toString().contains("hash-secreto"), "el hash no se audita");
            assertEquals("FIXTURE_TEST", auditado.get("proceso_sistema"));
            assertEquals(2, jdbc.queryForObject(
                    "select count(*) from auditoria where tabla = 'sesion_dos_pasos'", Integer.class));

            assertThrows(DataIntegrityViolationException.class, () -> transaccion.executeWithoutResult(estado -> {
                actor(jdbc);
                jdbc.update("""
                        insert into codigo_dos_pasos (id_usuario, proposito, codigo_hash, vence_en)
                        values (?, 'OTRO', 'x', now())
                        """, usuario);
            }));

            // misma consulta que SesionDosPasosRepository.borrarSesionesCerradas
            transaccion.executeWithoutResult(estado -> {
                actor(jdbc);
                jdbc.update("delete from public.sesion_dos_pasos v where v.id_usuario = ? "
                        + "and not exists (select 1 from auth.sessions s where s.id = v.id_sesion)", usuario);
            });
            assertEquals(List.of(abierta), jdbc.queryForList(
                    "select id_sesion from sesion_dos_pasos", UUID.class));

            transaccion.executeWithoutResult(estado -> {
                actor(jdbc);
                jdbc.update("delete from usuario where id = ?", usuario);
            });
            assertEquals(0, jdbc.queryForObject("select count(*) from codigo_dos_pasos", Integer.class));
            assertEquals(0, jdbc.queryForObject("select count(*) from sesion_dos_pasos", Integer.class));
            assertTrue(jdbc.queryForObject(
                    "select relrowsecurity from pg_class where oid = 'public.sesion_dos_pasos'::regclass",
                    Boolean.class));
        }
    }

    private static void actor(JdbcTemplate jdbc) {
        jdbc.queryForObject("select set_config('app.actor_sistema', 'FIXTURE_TEST', true)", String.class);
    }
}
