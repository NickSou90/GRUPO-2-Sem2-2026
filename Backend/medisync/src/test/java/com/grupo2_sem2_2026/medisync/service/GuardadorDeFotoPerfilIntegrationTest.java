package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.config.AuditoriaTransaccionConfig;
import com.grupo2_sem2_2026.medisync.config.UsuarioAuditoriaAspect;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.UsuarioInexistenteException;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.boot.jdbc.test.autoconfigure.AutoConfigureTestDatabase;
import org.springframework.context.annotation.Import;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionTemplate;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;
import org.testcontainers.postgresql.PostgreSQLContainer;

import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

/**
 * Persistencia de la ruta de la foto (migración V6) contra un PostgreSQL real: se guarda solo la
 * ruta, devuelve la anterior, queda auditada con el actor y no toca a otros usuarios.
 * Si no hay Docker, la clase se omite.
 */
@DataJpaTest(properties = "spring.jpa.hibernate.ddl-auto=validate")
@AutoConfigureTestDatabase(replace = AutoConfigureTestDatabase.Replace.NONE)
@Testcontainers(disabledWithoutDocker = true)
@Transactional(propagation = Propagation.NOT_SUPPORTED)
@Import({AuditoriaTransaccionConfig.class, UsuarioAuditoriaAspect.class, GuardadorDeFotoPerfil.class})
class GuardadorDeFotoPerfilIntegrationTest {

    @Container
    static final PostgreSQLContainer POSTGRES = new PostgreSQLContainer("postgres:17-alpine")
            .withInitScript("db/supabase-stub.sql");

    @DynamicPropertySource
    static void datasource(DynamicPropertyRegistry registry) {
        registry.add("spring.datasource.url", POSTGRES::getJdbcUrl);
        registry.add("spring.datasource.username", POSTGRES::getUsername);
        registry.add("spring.datasource.password", POSTGRES::getPassword);
        registry.add("spring.flyway.url", POSTGRES::getJdbcUrl);
        registry.add("spring.flyway.user", POSTGRES::getUsername);
        registry.add("spring.flyway.password", POSTGRES::getPassword);
    }

    @Autowired
    private JdbcTemplate jdbc;
    @Autowired
    private PlatformTransactionManager transactionManager;
    @Autowired
    private GuardadorDeFotoPerfil guardador;

    private long ana;
    private long beto;

    @BeforeEach
    void datos() {
        SecurityContextHolder.clearContext();
        jdbc.execute("truncate public.auditoria, public.usuario cascade");
        long[] ids = new TransactionTemplate(transactionManager).execute(estado -> {
            jdbc.queryForObject("select set_config('app.actor_sistema', 'FIXTURE_TEST', true)", String.class);
            long a = jdbc.queryForObject("insert into usuario (ci, nombre, apellido, email, tipo) "
                    + "values ('39900001', 'Ana', 'A', 'ana@test.local', 'ADMINISTRADOR') returning id", Long.class);
            jdbc.update("insert into administrador (id) values (?)", a);
            long b = jdbc.queryForObject("insert into usuario (ci, nombre, apellido, email, tipo) "
                    + "values ('39900002', 'Beto', 'B', 'beto@test.local', 'ADMINISTRADOR') returning id", Long.class);
            jdbc.update("insert into administrador (id) values (?)", b);
            return new long[]{a, b};
        });
        ana = ids[0];
        beto = ids[1];
        jdbc.update("delete from public.auditoria");
        SesionDTO sesion = new SesionDTO("t", null, String.valueOf(ana), "ana@test.local", "Ana A", Perfil.ADMINISTRADOR);
        SecurityContextHolder.getContext().setAuthentication(UsernamePasswordAuthenticationToken.authenticated(
                sesion, null, List.of(new SimpleGrantedAuthority("ROLE_ADMINISTRADOR"))));
    }

    @AfterEach
    void limpiar() {
        SecurityContextHolder.clearContext();
    }

    private String ruta(long id) {
        return jdbc.queryForObject("select ruta_foto_perfil from usuario where id = ?", String.class, id);
    }

    @Test
    void guardaLaRutaDevuelveLaAnteriorYNoTocaAOtrosUsuarios() {
        assertEquals(Optional.empty(), guardador.asignarRuta(ana, "usuarios/1/a.png"));
        assertEquals("usuarios/1/a.png", ruta(ana));

        assertEquals(Optional.of("usuarios/1/a.png"), guardador.asignarRuta(ana, "usuarios/1/b.webp"));
        assertEquals("usuarios/1/b.webp", ruta(ana));
        assertEquals(null, ruta(beto));
    }

    @Test
    void quitarPoneNulaLaRutaYEsIdempotente() {
        guardador.asignarRuta(ana, "usuarios/1/a.png");

        assertEquals(Optional.of("usuarios/1/a.png"), guardador.asignarRuta(ana, null));
        assertEquals(Optional.empty(), guardador.asignarRuta(ana, null));
        assertEquals(null, ruta(ana));
    }

    @Test
    void elCambioQuedaAuditadoConElActorAutenticado() {
        guardador.asignarRuta(ana, "usuarios/1/a.png");

        assertEquals(1, jdbc.queryForObject("select count(*) from public.auditoria "
                + "where tipo_actor = 'USUARIO' and usuario_id = ? and operacion = 'UPDATE'", Integer.class, ana));
    }

    @Test
    void unUsuarioInexistenteLanzaExcepcion() {
        assertThrows(UsuarioInexistenteException.class, () -> guardador.asignarRuta(987654L, "x"));
    }
}
