package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.Usuario;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.boot.jdbc.test.autoconfigure.AutoConfigureTestDatabase;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;
import org.testcontainers.postgresql.PostgreSQLContainer;

import java.util.List;
import java.util.Set;
import java.util.stream.Collectors;

import static org.junit.jupiter.api.Assertions.assertEquals;

/**
 * V11 — búsquedas de texto sin distinguir mayúsculas ni tildes contra un PostgreSQL
 * real y descartable (Testcontainers), con la función {@code normalizar_busqueda}
 * creada por la migración. Si no hay Docker, la clase se omite.
 */
@DataJpaTest(properties = "spring.jpa.hibernate.ddl-auto=validate")
@AutoConfigureTestDatabase(replace = AutoConfigureTestDatabase.Replace.NONE)
@Testcontainers(disabledWithoutDocker = true)
class BusquedaTextoIntegrationTest {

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
    private UsuarioRepository usuarioRepository;
    @Autowired
    private EspecialidadRepository especialidadRepository;

    @BeforeEach
    void cargarDatos() {
        // la auditoría (V5) rechaza escrituras sin actor: los datos de prueba son del sistema
        jdbc.queryForObject("select set_config('app.actor_sistema', 'FIXTURE_TEST', true)", String.class);
        usuario("39900201", "Martín", "Vélez", "mvelez@test.local");
        usuario("39900202", "Ana", "VELEZ", "ana.velez@test.local");
        usuario("39900203", "Sofía", "Núñez", "sofia.nunez@test.local");
        usuario("39900204", "Jose", "Pérez", "JOSE.PEREZ@test.local");
        especialidad("Traumatología");
        especialidad("Gastroenterología");
    }

    @ParameterizedTest
    @ValueSource(strings = {"velez", "Velez", "vélez", "Vélez", "VÉLEZ", "elez"})
    void encuentraApellidoConYSinTildesNiMayusculas(String busqueda) {
        assertEquals(Set.of("Vélez", "VELEZ"), apellidos(contiene("apellido", busqueda)));
    }

    @ParameterizedTest
    @ValueSource(strings = {"nunez", "NÚÑEZ", "Nuñez"})
    void laEnieCuentaComoN(String busqueda) {
        assertEquals(Set.of("Núñez"), apellidos(contiene("apellido", busqueda)));
    }

    @ParameterizedTest
    @ValueSource(strings = {"martin velez", "MARTÍN VÉLEZ", "tin vé"})
    void buscaEnUnaExpresionCompuestaComoElNombreCompleto(String busqueda) {
        Specification<Usuario> nombreCompleto = (root, query, cb) -> BusquedaTexto.contiene(cb,
                cb.concat(cb.concat(root.<String>get("nombre"), " "), root.<String>get("apellido")),
                busqueda);

        assertEquals(Set.of("Vélez"), apellidos(nombreCompleto));
    }

    @ParameterizedTest
    @ValueSource(strings = {"josé.pérez", "jose.perez@TEST"})
    void buscaEnCorreos(String busqueda) {
        assertEquals(Set.of("Pérez"), apellidos(contiene("correo", busqueda)));
    }

    @ParameterizedTest
    @ValueSource(strings = {"%", "_", "\\"})
    void losComodinesSeBuscanLiteralmente(String busqueda) {
        assertEquals(Set.of(), apellidos(contiene("apellido", busqueda)));
    }

    @ParameterizedTest
    @ValueSource(strings = {"traumatologia", "TRAUMATOLOGÍA", "Traumato"})
    void buscaUnaEspecialidadSinTildes(String busqueda) {
        assertEquals(Set.of("Traumatología"), especialidades(busqueda));
    }

    @ParameterizedTest
    @ValueSource(strings = {"logia", "LOGÍA"})
    void unaParteComunEncuentraTodasLasQueLaTienen(String busqueda) {
        // Cardiología viene de los datos de demostración de V2
        assertEquals(Set.of("Cardiología", "Traumatología", "Gastroenterología"), especialidades(busqueda));
    }

    private Set<String> especialidades(String busqueda) {
        List<Especialidad> encontradas = especialidadRepository.findAll(
                (root, query, cb) -> BusquedaTexto.contiene(cb, root.get("nombre"), busqueda));
        return encontradas.stream().map(Especialidad::getNombre).collect(Collectors.toSet());
    }

    private static Specification<Usuario> contiene(String campo, String busqueda) {
        return (root, query, cb) -> BusquedaTexto.contiene(cb, root.get(campo), busqueda);
    }

    private Set<String> apellidos(Specification<Usuario> spec) {
        return usuarioRepository.findAll(spec).stream()
                .map(Usuario::getApellido)
                .collect(Collectors.toSet());
    }

    private void usuario(String ci, String nombre, String apellido, String email) {
        jdbc.update("insert into usuario (ci, nombre, apellido, email, tipo) values (?, ?, ?, ?, 'FUNCIONARIO')",
                ci, nombre, apellido, email);
    }

    private void especialidad(String nombre) {
        jdbc.update("insert into especialidad (nombre, requiere_pase) values (?, false)", nombre);
    }
}
