package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.dto.AuditoriaDTO;
import com.grupo2_sem2_2026.medisync.dto.AuditoriaFiltro;
import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import com.grupo2_sem2_2026.medisync.model.OperacionAuditoria;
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
import java.util.function.Supplier;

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
        jdbc.execute("truncate public.auditoria, public.usuario, public.especialidad, public.consultorio cascade");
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

    private List<Long> idsDe(AuditoriaFiltro filtro) {
        return repositorio.buscar(filtro, PageRequest.of(0, 20)).getContent().stream().map(AuditoriaDTO::id).toList();
    }

    private long nuevoAdministrador(String ci, String nombre, String apellido) {
        long id = jdbc.queryForObject("insert into usuario (ci, nombre, apellido, email, tipo) "
                + "values (?, ?, ?, ?, 'ADMINISTRADOR') returning id", Long.class, ci, nombre, apellido, ci + "@test.local");
        jdbc.update("insert into administrador (id) values (?)", id);
        return id;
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
