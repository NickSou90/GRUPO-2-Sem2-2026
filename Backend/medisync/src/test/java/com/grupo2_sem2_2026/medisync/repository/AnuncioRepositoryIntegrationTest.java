package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.Anuncio;
import org.hibernate.Hibernate;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.boot.jdbc.test.autoconfigure.AutoConfigureTestDatabase;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;
import org.testcontainers.postgresql.PostgreSQLContainer;

import java.util.List;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * RF-06 y RF-19 — Cartelera contra un PostgreSQL real y descartable
 * (Testcontainers): orden, desempate, autor e imágenes de la página, y la
 * carga, edición y eliminación de un anuncio con sus archivos. Si no hay
 * Docker, la clase se omite.
 */
@DataJpaTest(properties = "spring.jpa.hibernate.ddl-auto=validate")
@AutoConfigureTestDatabase(replace = AutoConfigureTestDatabase.Replace.NONE)
@Testcontainers(disabledWithoutDocker = true)
class AnuncioRepositoryIntegrationTest {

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
    private AnuncioRepository anuncioRepository;

    private long viejo;
    private long empateMenorId;
    private long empateMayorId;
    private long nuevo;

    @BeforeEach
    void cargarDatos() {
        // la auditoría (V5) rechaza escrituras sin actor: los datos de prueba son del sistema
        jdbc.queryForObject("select set_config('app.actor_sistema', 'FIXTURE_TEST', true)", String.class);
        long funcionario = jdbc.queryForObject(
                "insert into usuario (ci, nombre, apellido, email, tipo) "
                        + "values ('39900100', 'Lucía', 'Pérez', 'cartelera@test.local', 'FUNCIONARIO') returning id",
                Long.class);
        jdbc.update("insert into funcionario (id) values (?)", funcionario);

        viejo = anuncio(funcionario, "2026-10-01T09:00:00-03:00");
        empateMenorId = anuncio(funcionario, "2026-10-15T09:00:00-03:00");
        empateMayorId = anuncio(funcionario, "2026-10-15T09:00:00-03:00");
        nuevo = anuncio(funcionario, "2026-10-30T09:00:00-03:00");
        jdbc.update("insert into anuncio_imagen (id_anuncio, ruta_imagen) values (?, 'a.jpg'), (?, 'b.png')",
                nuevo, nuevo);
    }

    @Test
    void ordenaDelMasNuevoAlMasViejoYDesempataPorIdSinRepetirEntrePaginas() {
        Page<Anuncio> primera = anuncioRepository.findAllByOrderByFechaPublicacionDescIdDesc(PageRequest.of(0, 2));
        Page<Anuncio> segunda = anuncioRepository.findAllByOrderByFechaPublicacionDescIdDesc(PageRequest.of(1, 2));

        assertEquals(List.of(nuevo, empateMayorId), primera.map(Anuncio::getId).getContent());
        assertEquals(List.of(empateMenorId, viejo), segunda.map(Anuncio::getId).getContent());
        assertEquals(4, primera.getTotalElements());
    }

    @Test
    void traeElAutorEnLaMismaConsultaYLasImagenesDelAnuncio() {
        Anuncio masNuevo = anuncioRepository.findAllByOrderByFechaPublicacionDescIdDesc(PageRequest.of(0, 1))
                .getContent().get(0);

        assertTrue(Hibernate.isInitialized(masNuevo.getFuncionario()));
        assertEquals("Lucía", masNuevo.getFuncionario().getNombre());
        assertEquals(Set.of("a.jpg", "b.png"), masNuevo.getRutasImagen());
    }

    // ------------------------------------------------- RF-19: editar y eliminar

    @Test
    void findConDetalleByIdTraeAutorYArchivosYVacioSiNoExiste() {
        Anuncio anuncio = anuncioRepository.findConDetalleById(nuevo).orElseThrow();

        assertTrue(Hibernate.isInitialized(anuncio.getFuncionario()));
        assertTrue(Hibernate.isInitialized(anuncio.getRutasImagen()));
        assertEquals(Set.of("a.jpg", "b.png"), anuncio.getRutasImagen());
        assertTrue(anuncioRepository.findConDetalleById(-1L).isEmpty());
    }

    @Test
    void editarLosArchivosActualizaSoloLasFilasDeAnuncioImagen() {
        Anuncio anuncio = anuncioRepository.findConDetalleById(nuevo).orElseThrow();
        anuncio.getRutasImagen().remove("a.jpg");
        anuncio.getRutasImagen().add("c/2.mp4");
        anuncioRepository.flush();

        assertEquals(List.of("b.png", "c/2.mp4"), jdbc.queryForList(
                "select ruta_imagen from anuncio_imagen where id_anuncio = ? order by ruta_imagen",
                String.class, nuevo));
    }

    @Test
    void eliminarElAnuncioBorraTambienSusArchivosYNoTocaLosDemas() {
        anuncioRepository.delete(anuncioRepository.findConDetalleById(nuevo).orElseThrow());
        anuncioRepository.flush();

        assertEquals(0, jdbc.queryForObject(
                "select count(*) from anuncio_imagen where id_anuncio = ?", Integer.class, nuevo));
        assertEquals(3, anuncioRepository.count());
    }

    private long anuncio(long funcionario, String fechaPublicacion) {
        return jdbc.queryForObject(
                "insert into anuncio (titulo, texto, fecha_publicacion, id_funcionario) "
                        + "values ('Aviso', 'Texto', ?::timestamptz, ?) returning id",
                Long.class, fechaPublicacion, funcionario);
    }
}
