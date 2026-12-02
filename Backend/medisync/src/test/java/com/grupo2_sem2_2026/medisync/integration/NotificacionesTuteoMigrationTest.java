package com.grupo2_sem2_2026.medisync.integration;

import io.zonky.test.db.postgres.embedded.EmbeddedPostgres;
import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.Test;
import org.springframework.core.io.ClassPathResource;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DataSourceTransactionManager;
import org.springframework.jdbc.datasource.init.ResourceDatabasePopulator;
import org.springframework.transaction.support.TransactionTemplate;

import java.util.LinkedHashMap;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;

/** V17: las notificaciones ya guardadas pasan a tuteo; las demás quedan como estaban. */
class NotificacionesTuteoMigrationTest {

    /** Mensaje guardado antes de la V17 → mensaje esperado después. */
    private static final Map<String, String> MENSAJES = new LinkedHashMap<>();

    static {
        MENSAJES.put("Los datos de su consulta ya están disponibles en su historia clínica.",
                "Los datos de tu consulta ya están disponibles en tu historia clínica.");
        MENSAJES.put("Bienvenido/a a MediSync. Le enviamos a su correo el enlace para activar su cuenta.",
                "Te damos la bienvenida a MediSync. Te enviamos a tu correo el enlace para activar tu cuenta.");
        MENSAJES.put("Le enviamos a su correo un enlace para restablecer su contraseña. "
                        + "Si no lo solicitó, ignórelo: su contraseña sigue siendo la misma.",
                "Te enviamos a tu correo un enlace para restablecer tu contraseña. "
                        + "Si no lo solicitaste, ignóralo: tu contraseña sigue siendo la misma.");
        MENSAJES.put("Se le otorgó un pase para la especialidad Cardiología, válido hasta el 01/03/2027.",
                "Te otorgaron un pase para la especialidad Cardiología, válido hasta el 01/03/2027.");
        MENSAJES.put("Le recordamos su consulta de Cardiología con Marta Suárez el 04/11/2026 a las 09:30.",
                "Te recordamos tu consulta de Cardiología con Marta Suárez el 04/11/2026 a las 09:30.");
        MENSAJES.put("Su reserva de Pediatría con Ana Pérez del 05/11/2026 a las 10:00 expiró porque no se "
                        + "presentó al menos 15 minutos antes de la consulta. Como sanción por no asistir sin "
                        + "cancelar en plazo, el pase utilizado fue consumido y se perdió.",
                "Tu reserva de Pediatría con Ana Pérez del 05/11/2026 a las 10:00 expiró porque no te "
                        + "presentaste al menos 15 minutos antes de la consulta. Como sanción por no asistir sin "
                        + "cancelar en plazo, el pase utilizado fue consumido y se perdió.");
        MENSAJES.put("Su pase para la especialidad Neurología vence el 09/12/2026. "
                        + "Si lo necesita, pida a su médico que lo renueve.",
                "Tu pase para la especialidad Neurología vence el 09/12/2026. "
                        + "Si lo necesitas, pide a tu médico que lo renueve.");
        // Un texto que no salió de un formato fijo del backend no se toca.
        MENSAJES.put("Su mensaje libre de otra versión.", "Su mensaje libre de otra versión.");
    }

    @Test
    void actualizarDesdeV16PasaATuteoLasNotificacionesGuardadas() throws Exception {
        try (EmbeddedPostgres base = EmbeddedPostgres.builder().setPort(0).start()) {
            var datasource = base.getPostgresDatabase();
            new ResourceDatabasePopulator(new ClassPathResource("db/supabase-stub.sql")).execute(datasource);
            Flyway.configure().dataSource(datasource).target("16").load().migrate();
            JdbcTemplate jdbc = new JdbcTemplate(datasource);
            var transaccion = new TransactionTemplate(new DataSourceTransactionManager(datasource));

            Map<Long, String> ids = new LinkedHashMap<>();
            transaccion.executeWithoutResult(estado -> {
                jdbc.queryForObject("select set_config('app.actor_sistema', 'FIXTURE_TEST', true)", String.class);
                Long usuario = jdbc.queryForObject("""
                        insert into usuario (ci, nombre, apellido, email, tipo)
                        values ('39990201', 'Paciente', 'Prueba', 'tuteo@pruebas.medisync.uy', 'PACIENTE')
                        returning id
                        """, Long.class);
                MENSAJES.keySet().forEach(mensaje -> ids.put(jdbc.queryForObject(
                        "insert into notificacion (mensaje, id_usuario, titulo) values (?, ?, ?) returning id",
                        Long.class, mensaje, usuario, "Nueva consulta en su historia clínica"), mensaje));
            });

            Flyway.configure().dataSource(datasource).load().migrate();
            // Idempotente: una segunda pasada (p. ej. un repair) no cambia nada.
            Flyway.configure().dataSource(datasource).load().migrate();

            ids.forEach((id, original) -> {
                assertEquals(MENSAJES.get(original),
                        jdbc.queryForObject("select mensaje from notificacion where id = ?", String.class, id));
                assertEquals("Nueva consulta en tu historia clínica",
                        jdbc.queryForObject("select titulo from notificacion where id = ?", String.class, id));
            });
        }
    }
}
