package com.grupo2_sem2_2026.medisync.integration;

import io.zonky.test.db.postgres.embedded.EmbeddedPostgres;
import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.Test;
import org.springframework.core.io.ClassPathResource;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DataSourceTransactionManager;
import org.springframework.jdbc.datasource.init.ResourceDatabasePopulator;
import org.springframework.transaction.support.TransactionTemplate;

import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

class PreferenciaNotificacionesMigrationTest {

    @Test
    void actualizarDesdeV11HabilitaCorreoParaPacientesExistentesYNuevos() throws Exception {
        try (EmbeddedPostgres base = EmbeddedPostgres.builder().setPort(0).start()) {
            var datasource = base.getPostgresDatabase();
            new ResourceDatabasePopulator(new ClassPathResource("db/supabase-stub.sql")).execute(datasource);
            Flyway.configure().dataSource(datasource).target("11").load().migrate();
            JdbcTemplate jdbc = new JdbcTemplate(datasource);
            // Deben coincidir con las migraciones ya aplicadas en la base compartida.
            assertEquals(List.of(532068382, -920716719, -640954531), jdbc.queryForList(
                    "select checksum from flyway_schema_history where version in ('9', '10', '11') "
                            + "order by installed_rank", Integer.class));
            assertFalse(jdbc.queryForObject("""
                    select exists (select 1 from information_schema.columns
                    where table_schema = 'public' and table_name = 'paciente'
                    and column_name = 'notificaciones_email')
                    """, Boolean.class));
            var transaccion = new TransactionTemplate(new DataSourceTransactionManager(datasource));

            Long existente = transaccion.execute(estado -> {
                actor(jdbc);
                return insertarPaciente(jdbc, "39990101", "existente@pruebas.medisync.uy");
            });

            Flyway.configure().dataSource(datasource).load().migrate();

            assertEquals("12", jdbc.queryForObject(
                    "select version from flyway_schema_history order by installed_rank desc limit 1", String.class));
            assertTrue(preferencia(jdbc, existente));
            transaccion.executeWithoutResult(estado -> {
                actor(jdbc);
                Long nuevo = insertarPaciente(jdbc, "39990102", "nuevo@pruebas.medisync.uy");
                assertTrue(preferencia(jdbc, nuevo));
                jdbc.update("update paciente set notificaciones_email = false where id = ?", existente);
                jdbc.update("update paciente set registrado = true where id = ?", existente);
            });

            Flyway.configure().dataSource(datasource).load().migrate();
            assertFalse(preferencia(jdbc, existente));
        }
    }

    private static void actor(JdbcTemplate jdbc) {
        jdbc.queryForObject("select set_config('app.actor_sistema', 'FIXTURE_TEST', true)", String.class);
    }

    private static Long insertarPaciente(JdbcTemplate jdbc, String ci, String correo) {
        Long id = jdbc.queryForObject("""
                insert into usuario (ci, nombre, apellido, email, tipo)
                values (?, 'Paciente', 'Prueba', ?, 'PACIENTE') returning id
                """, Long.class, ci, correo);
        jdbc.update("insert into paciente (id) values (?)", id);
        return id;
    }

    private static boolean preferencia(JdbcTemplate jdbc, Long pacienteId) {
        return Boolean.TRUE.equals(jdbc.queryForObject(
                "select notificaciones_email from paciente where id = ?", Boolean.class, pacienteId));
    }
}
