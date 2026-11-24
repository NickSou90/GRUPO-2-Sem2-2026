package com.grupo2_sem2_2026.medisync.integration;

import com.grupo2_sem2_2026.medisync.dto.OcupacionCuposDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservasCanceladasDTO;
import com.grupo2_sem2_2026.medisync.dto.UsoCanalesDTO;
import com.grupo2_sem2_2026.medisync.model.CanalAcceso;
import com.grupo2_sem2_2026.medisync.service.EstadisticasService;
import com.grupo2_sem2_2026.medisync.service.UsoCanalService;
import io.zonky.test.db.postgres.embedded.EmbeddedPostgres;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.core.io.ClassPathResource;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.init.ResourceDatabasePopulator;
import org.springframework.test.annotation.DirtiesContext;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.context.bean.override.mockito.MockitoBean;

import java.io.IOException;
import java.time.LocalDate;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * Estadísticas del administrador contra PostgreSQL real (migraciones y trigger de
 * auditoría incluidos): registro del canal de login y consultas de agregación.
 */
@SpringBootTest(properties = {
        "spring.config.import=", "medisync.recordatorios.cron=-",
        "SUPABASE_URL=", "SUPABASE_ANON_KEY=", "SUPABASE_SECRET_KEY="
})
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS)
class EstadisticasPersistenciaTest {

    private static final EmbeddedPostgres POSTGRES = crearBase();

    @DynamicPropertySource
    static void datasource(DynamicPropertyRegistry propiedades) {
        propiedades.add("spring.datasource.url", () -> POSTGRES.getJdbcUrl("postgres", "postgres"));
        propiedades.add("spring.datasource.username", () -> "postgres");
        propiedades.add("spring.datasource.password", () -> "");
    }

    private static EmbeddedPostgres crearBase() {
        try {
            EmbeddedPostgres base = EmbeddedPostgres.builder()
                    .setPort(0)
                    .setServerConfig("lc_messages", "C")
                    .start();
            new ResourceDatabasePopulator(new ClassPathResource("db/supabase-stub.sql"))
                    .execute(base.getPostgresDatabase());
            return base;
        } catch (IOException exception) {
            throw new IllegalStateException("No se pudo crear PostgreSQL aislado para las estadísticas.", exception);
        }
    }

    @AfterAll
    static void cerrarBase() throws IOException {
        POSTGRES.close();
    }

    @Autowired
    JdbcTemplate jdbc;
    @Autowired
    UsoCanalService usoCanalService;
    @Autowired
    EstadisticasService estadisticasService;
    @MockitoBean
    SupabaseAuthIntegration auth;

    private long auditoriasDeCanal(Long pacienteId) {
        Long cantidad = jdbc.queryForObject("""
                select count(*) from public.auditoria
                where tabla = 'paciente' and proceso_sistema = 'LOGIN_CANAL' and fila_id ->> 'id' = ?
                """, Long.class, String.valueOf(pacienteId));
        return cantidad == null ? 0 : cantidad;
    }

    @Test
    void elLoginMarcaElCanalUnaSolaVezYLaEstadisticaLoRefleja() {
        Long pacienteId = jdbc.queryForObject(
                "select id from public.usuario where email = 'paciente.demo@example.com'", Long.class);
        UsoCanalesDTO antes = estadisticasService.usoCanales();

        usoCanalService.registrarAcceso(pacienteId, CanalAcceso.WEB);
        usoCanalService.registrarAcceso(pacienteId, CanalAcceso.WEB);

        assertEquals(Boolean.TRUE, jdbc.queryForObject(
                "select usa_web from public.paciente where id = ?", Boolean.class, pacienteId));
        // el segundo login no vuelve a escribir la fila
        assertEquals(1, auditoriasDeCanal(pacienteId));

        usoCanalService.registrarAcceso(pacienteId, CanalAcceso.MOVIL);
        UsoCanalesDTO despues = estadisticasService.usoCanales();

        assertEquals(antes.totalPacientes(), despues.totalPacientes());
        assertEquals(antes.ambas() + 1, despues.ambas());
        assertEquals(despues.totalPacientes(),
                despues.soloWeb() + despues.soloMovil() + despues.ambas() + despues.ninguna());
    }

    @Test
    void lasEstadisticasDeReservasYCuposCorrenContraLaBase() {
        LocalDate desde = LocalDate.of(2026, 1, 1);
        LocalDate hasta = LocalDate.of(2026, 12, 31);

        ReservasCanceladasDTO reservas = estadisticasService.reservasCanceladas(desde, hasta);
        OcupacionCuposDTO cupos = estadisticasService.ocupacionCupos(desde, hasta);

        assertTrue(reservas.canceladas() >= 0 && reservas.canceladas() <= reservas.totalReservas());
        assertTrue(cupos.cuposReservados() >= 0 && cupos.cuposReservados() <= cupos.cuposOfrecidos());
    }
}
