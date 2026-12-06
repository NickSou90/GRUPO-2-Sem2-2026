package com.grupo2_sem2_2026.medisync.integration;

import com.grupo2_sem2_2026.medisync.dto.FiltroReservasPaciente;
import com.grupo2_sem2_2026.medisync.dto.ReservaDetalleDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.dto.TurnoDTO;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.ReservaService;
import com.grupo2_sem2_2026.medisync.service.TurnoService;
import io.zonky.test.db.postgres.embedded.EmbeddedPostgres;
import jakarta.persistence.EntityManagerFactory;
import org.hibernate.SessionFactory;
import org.hibernate.stat.Statistics;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.core.io.ClassPathResource;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.init.ResourceDatabasePopulator;
import org.springframework.test.annotation.DirtiesContext;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

import java.io.IOException;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.time.ZoneId;
import java.time.temporal.TemporalAdjusters;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * Cuenta las sentencias SQL de los listados que cargan reservas, contra PostgreSQL real.
 *
 * <p>Protege contra el problema N+1: una relación que Hibernate resuelve con una consulta
 * por fila (como pasaba con la relación inversa {@code ReservaOrden.consulta}). Los resultados
 * no cambian, pero cada reserva suma un viaje a la base y en Render se nota en cada pantalla.
 * Se cargan {@value #RESERVAS} reservas: con un N+1 las sentencias crecen con ellas y superan
 * el máximo.</p>
 */
@SpringBootTest(properties = {
        "spring.config.import=", "medisync.recordatorios.cron=-",
        "SUPABASE_URL=", "SUPABASE_ANON_KEY=", "SUPABASE_SECRET_KEY=",
        "spring.jpa.properties.hibernate.generate_statistics=true"
})
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS)
class ConsultasPorListadoPersistenciaTest {

    /** Reservas que se cargan para el paciente de V2, todas el próximo lunes. */
    private static final int RESERVAS = 6;

    /**
     * Máximo de sentencias por listado: hoy son 2 (la cuenta de la sesión y el listado, o los
     * turnos y sus reservas). Queda un margen de 1 para cambios legítimos.
     */
    private static final int MAX_SENTENCIAS = 3;

    /** Zona horaria con la que el servicio de turnos calcula la fecha de referencia. */
    private static final ZoneId ZONA_OPERACIONES = ZoneId.of("America/Montevideo");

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
            throw new IllegalStateException("No se pudo crear PostgreSQL aislado para contar consultas.", exception);
        }
    }

    @AfterAll
    static void cerrarBase() throws IOException {
        POSTGRES.close();
    }

    @Autowired
    JdbcTemplate jdbc;
    @Autowired
    PlatformTransactionManager transactionManager;
    @Autowired
    EntityManagerFactory entityManagerFactory;
    @Autowired
    ReservaService reservaService;
    @Autowired
    TurnoService turnoService;
    @MockitoBean
    SupabaseAuthIntegration auth;
    @MockitoBean
    SupabaseStorageIntegration storage;

    private SesionDTO sesionPaciente;

    @BeforeEach
    void cargarReservas() {
        Long pacienteId = jdbc.queryForObject(
                "select id from public.usuario where ci = '10000004' and tipo = 'PACIENTE'", Long.class);
        sesionPaciente = new SesionDTO("t", null, String.valueOf(pacienteId), null, null, Perfil.PACIENTE);
        Integer existentes = jdbc.queryForObject(
                "select count(*) from public.reserva_orden where id_paciente = ?", Integer.class, pacienteId);
        if (existentes != null && existentes > 0) {
            return;
        }
        // El próximo lunes (o hoy, si es lunes): la fecha que usa el listado de turnos.
        LocalDate lunes = LocalDate.now(ZONA_OPERACIONES).with(TemporalAdjusters.nextOrSame(DayOfWeek.MONDAY));
        new TransactionTemplate(transactionManager).executeWithoutResult(estado -> {
            jdbc.queryForObject("select set_config('app.actor_sistema', 'FIXTURE_TEST', true)", String.class);
            // El paciente de V2 está en el padrón sin cuenta: el historial pide una cuenta activa.
            jdbc.update("update public.paciente set registrado = true where id = ?", pacienteId);
            jdbc.update("""
                    insert into public.reserva_orden (fecha, hora, numero, estado, id_paciente, id_turno)
                    select ?, t.hora_inicio + make_interval(mins => 15 * (n - 1)), n, 'RESERVADO', ?, t.id
                    from public.turno_semanal t
                    cross join generate_series(1, ?) as n
                    where t.dia = 'LUNES'
                    """, lunes, pacienteId, RESERVAS);
        });
    }

    private Statistics estadisticas() {
        Statistics estadisticas = entityManagerFactory.unwrap(SessionFactory.class).getStatistics();
        estadisticas.clear();
        return estadisticas;
    }

    @Test
    void elHistorialDeReservasNoHaceUnaConsultaPorReserva() {
        Statistics estadisticas = estadisticas();

        Page<ReservaDetalleDTO> historial = reservaService.listarReservas(
                sesionPaciente, new FiltroReservasPaciente(null, null, null, null), PageRequest.of(0, 100));

        assertEquals(RESERVAS, historial.getContent().size());
        long sentencias = estadisticas.getPrepareStatementCount();
        assertTrue(sentencias <= MAX_SENTENCIAS,
                "El historial de " + RESERVAS + " reservas ejecutó " + sentencias
                        + " sentencias SQL (máximo " + MAX_SENTENCIAS + "): posible N+1.");
    }

    @Test
    void losTurnosHabilitadosNoHacenUnaConsultaPorReserva() {
        Statistics estadisticas = estadisticas();

        Page<TurnoDTO> turnos = turnoService.listarTurnosHabilitados(
                sesionPaciente, PageRequest.of(0, 100, Sort.by("id")));

        assertTrue(turnos.getContent().size() >= 1);
        long sentencias = estadisticas.getPrepareStatementCount();
        assertTrue(sentencias <= MAX_SENTENCIAS,
                "Los turnos habilitados (con " + RESERVAS + " reservas activas) ejecutaron " + sentencias
                        + " sentencias SQL (máximo " + MAX_SENTENCIAS + "): posible N+1.");
    }
}
