package com.grupo2_sem2_2026.medisync.integration;

import com.grupo2_sem2_2026.medisync.dto.RegistroPacienteRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import com.grupo2_sem2_2026.medisync.exception.CuentaYaRegistradaException;
import com.grupo2_sem2_2026.medisync.service.UsuarioService;
import io.zonky.test.db.postgres.embedded.EmbeddedPostgres;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.core.io.ClassPathResource;
import org.springframework.http.MediaType;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import com.grupo2_sem2_2026.medisync.service.PoliticaPrivacidad;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DataSourceTransactionManager;
import org.springframework.jdbc.datasource.init.ResourceDatabasePopulator;
import org.springframework.test.annotation.DirtiesContext;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

import javax.sql.DataSource;
import java.io.IOException;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.CopyOnWriteArrayList;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.Executors;
import java.util.concurrent.TimeUnit;
import java.util.function.Consumer;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.doAnswer;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

// PostgreSQL descartable: aplica las migraciones reales y no lee el .env.
// Auth se simula en su propia conexión, fuera de la transacción del registro.
@SpringBootTest(properties = {
        "spring.config.import=", "medisync.recordatorios.cron=-",
        "SUPABASE_URL=", "SUPABASE_ANON_KEY=", "SUPABASE_SECRET_KEY="
})
@AutoConfigureMockMvc
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS)
class RegistroPacientePersistenciaTest {
    private static final EmbeddedPostgres POSTGRES = crearBase();
    private static final JdbcTemplate AUTH = new JdbcTemplate(POSTGRES.getPostgresDatabase());
    private static final String CORREO = "registro.aislado@pruebas.medisync.uy";
    private static final String CI = "39990001";

    @DynamicPropertySource
    static void datasource(DynamicPropertyRegistry propiedades) {
        propiedades.add("spring.datasource.url", () -> POSTGRES.getJdbcUrl("postgres", "postgres"));
        propiedades.add("spring.datasource.username", () -> "postgres");
        propiedades.add("spring.datasource.password", () -> "");
    }

    private static EmbeddedPostgres crearBase() {
        try {
            // mensajes del servidor en inglés, como Supabase: Hibernate identifica la restricción
            // violada (p. ej. usuario_email_uk) leyendo ese texto; con la configuración regional en
            // español del equipo no la reconoce y la colisión de correo sale como 500 en vez de 409
            EmbeddedPostgres base = EmbeddedPostgres.builder()
                    .setPort(0)
                    .setServerConfig("lc_messages", "C")
                    .start();
            new ResourceDatabasePopulator(new ClassPathResource("db/supabase-stub.sql"))
                    .execute(base.getPostgresDatabase());
            return base;
        } catch (IOException exception) {
            throw new IllegalStateException("No se pudo crear PostgreSQL aislado para el registro.", exception);
        }
    }

    @AfterAll
    static void cerrarBase() throws IOException {
        POSTGRES.close();
    }

    @Autowired
    MockMvc mvc;
    @Autowired
    JdbcTemplate jdbc;
    @Autowired
    UsuarioService usuarios;
    @Autowired
    UsuarioRepository repositorioUsuarios;
    @Autowired
    PlatformTransactionManager transacciones;
    @MockitoBean
    SupabaseAuthIntegration auth;

    private final List<Long> pacientes = new ArrayList<>();
    private final List<UUID> cuentas = new CopyOnWriteArrayList<>();

    @BeforeEach
    void configurarAuthAislado() {
        when(auth.registrarCuenta(anyString(), anyString())).thenAnswer(invocacion -> nuevaCuentaAuth());
        doAnswer(invocacion -> {
            AUTH.update("delete from auth.users where id = ?", invocacion.getArgument(0, UUID.class));
            return null;
        }).when(auth).eliminarCuenta(any());
    }

    private UUID nuevaCuentaAuth() {
        UUID id = UUID.randomUUID();
        AUTH.update("insert into auth.users(id) values (?)", id);
        cuentas.add(id);
        return id;
    }

    @AfterEach
    void limpiarEscenario() {
        comoSistema(jdbc, db -> {
            for (Long id : pacientes) db.update("delete from public.usuario where id = ?", id);
        });
        for (UUID id : cuentas) AUTH.update("delete from auth.users where id = ?", id);
    }

    /**
     * La auditoría (V5) rechaza escrituras sin actor. Este test no corre dentro de una transacción
     * (el registro tiene que confirmarse de verdad), así que sus datos de prueba se escriben en una
     * transacción propia con el actor de sistema declarado, igual que el resto de los tests de
     * integración ({@code FIXTURE_TEST}).
     */
    private static void comoSistema(JdbcTemplate db, Consumer<JdbcTemplate> escrituras) {
        DataSource origen = db.getDataSource();
        new TransactionTemplate(new DataSourceTransactionManager(origen)).executeWithoutResult(estado -> {
            db.queryForObject("select set_config('app.actor_sistema', 'FIXTURE_TEST', true)", String.class);
            escrituras.accept(db);
        });
    }

    @ParameterizedTest
    @ValueSource(strings = {"39990001", "3999001"})
    void postPersisteLaCuentaEnLaFilaDelPadronYDevuelve201(String ci) throws Exception {
        long id = paciente(ci, "padron.aislado@pruebas.medisync.uy");
        mvc.perform(post("/api/pacientes/registro").contentType(MediaType.APPLICATION_JSON)
                        .content(json(ci, CORREO)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.usuarioId").value(id))
                .andExpect(jsonPath("$.nombre").value("Paciente del padrón"))
                .andExpect(jsonPath("$.email").value(CORREO));

        Map<String, Object> fila = fila(id);
        assertEquals(cuentas.getFirst(), fila.get("auth_id"));
        assertEquals(CORREO, fila.get("email"));
        assertEquals("PACIENTE", fila.get("tipo"));
        assertEquals("Paciente del padrón", fila.get("nombre"));
        assertEquals("Prueba", fila.get("apellido"));
        assertEquals(true, fila.get("activo"));
        assertEquals(true, fila.get("registrado"));
        assertEquals(1, jdbc.queryForObject("select count(*) from usuario where ci = ? and tipo = 'PACIENTE'", Integer.class, ci));
        // V20: queda constancia de la versión de la política de privacidad aceptada y cuándo
        assertEquals(PoliticaPrivacidad.VERSION_VIGENTE, jdbc.queryForObject(
                "select privacidad_version from paciente where id = ?", String.class, id));
        assertEquals(1, jdbc.queryForObject(
                "select count(*) from paciente where id = ? and privacidad_aceptada_en is not null", Integer.class, id));
        verify(auth, never()).eliminarCuenta(any());
        mvc.perform(post("/api/pacientes/registro").contentType(MediaType.APPLICATION_JSON)
                        .content(json(ci, CORREO)))
                .andExpect(status().isConflict());
        verify(auth, times(1)).registrarCuenta(anyString(), anyString());
    }

    @Test
    void rechazaCiAusenteYCorreoDuplicadoSinCrearCuentasAuth() throws Exception {
        paciente(CI, "padron.aislado@pruebas.medisync.uy");
        paciente("39990002", CORREO);
        mvc.perform(post("/api/pacientes/registro").contentType(MediaType.APPLICATION_JSON)
                        .content(json("39990009", CORREO)))
                .andExpect(status().isNotFound());
        mvc.perform(post("/api/pacientes/registro").contentType(MediaType.APPLICATION_JSON)
                        .content(json(CI, CORREO)))
                .andExpect(status().isConflict());
        verify(auth, never()).registrarCuenta(anyString(), anyString());
        assertTrue(cuentas.isEmpty());
    }

    @Test
    void colisionDeCorreoEnPostgresRevierteElPacienteYCompensaAuth() throws Exception {
        long id = paciente(CI, "padron.aislado@pruebas.medisync.uy");
        long competidor = paciente("39990002", "otro.aislado@pruebas.medisync.uy");
        doAnswer(invocacion -> {
            UUID authId = nuevaCuentaAuth();
            comoSistema(AUTH, db -> db.update("update public.usuario set email = ? where id = ?", CORREO, competidor));
            return authId;
        }).when(auth).registrarCuenta(anyString(), anyString());
        mvc.perform(post("/api/pacientes/registro").contentType(MediaType.APPLICATION_JSON)
                        .content(json(CI, CORREO)))
                .andExpect(status().isConflict());
        comprobarSinRegistro(id);
        comprobarCompensacion();
    }

    @Test
    void rollbackDespuesDelFlushNoDejaCuentaAuthNiCambiosParciales() {
        long id = paciente(CI, "padron.aislado@pruebas.medisync.uy");
        assertThrows(IllegalStateException.class, () -> new TransactionTemplate(transacciones)
                .executeWithoutResult(estado -> {
                    usuarios.registrarPaciente(solicitud());
                    throw new IllegalStateException("Fallo posterior al flush");
                }));
        comprobarSinRegistro(id);
        comprobarCompensacion();
    }

    @Test
    void dosRegistrosSimultaneosDeLaMismaCiCreanUnaSolaCuenta() throws Exception {
        long id = paciente(CI, "padron.aislado@pruebas.medisync.uy");
        var inicio = new CountDownLatch(2);
        try (var ejecutor = Executors.newFixedThreadPool(2)) {
            java.util.concurrent.Callable<Integer> registrar = () -> {
                inicio.countDown();
                if (!inicio.await(5, TimeUnit.SECONDS)) throw new IllegalStateException("No iniciaron ambas solicitudes");
                try {
                    usuarios.registrarPaciente(solicitud());
                    return 201;
                } catch (CuentaYaRegistradaException duplicada) {
                    return 409;
                }
            };
            var primera = ejecutor.submit(registrar);
            var segunda = ejecutor.submit(registrar);
            var resultados = List.of(primera.get(20, TimeUnit.SECONDS), segunda.get(20, TimeUnit.SECONDS));
            assertTrue(resultados.containsAll(List.of(201, 409)));
        }
        assertEquals(true, fila(id).get("registrado"));
        assertEquals(1, cuentas.size());
        verify(auth, times(1)).registrarCuenta(anyString(), anyString());
    }

    @Test
    void preferenciaDeCorreoPersisteEntreSolicitudesYNoSeRestableceAlEditarOtrosDatos() throws Exception {
        long id = paciente(CI, "padron.aislado@pruebas.medisync.uy");
        usuarios.registrarPaciente(solicitud());
        var sesion = new SesionDTO("jwt", null, Long.toString(id), CORREO, "Paciente", Perfil.PACIENTE);
        var autenticacion = UsernamePasswordAuthenticationToken.authenticated(
                sesion, null, List.of(new SimpleGrantedAuthority("ROLE_PACIENTE")));

        mvc.perform(get("/api/usuarios/perfil").with(authentication(autenticacion)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.notificacionesEmail").value(true));

        mvc.perform(put("/api/usuarios/" + id).with(authentication(autenticacion))
                        .contentType(MediaType.APPLICATION_JSON).content("{\"notificacionesEmail\":false}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.notificacionesEmail").value(false));

        // Otra solicitud carga la preferencia desde PostgreSQL, sin reutilizar la entidad anterior.
        mvc.perform(get("/api/usuarios/perfil").with(authentication(autenticacion)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.notificacionesEmail").value(false));

        for (String cuerpo : List.of("{\"telefono\":\"099123456\"}", "{\"notificacionesEmail\":null}")) {
            mvc.perform(put("/api/usuarios/" + id).with(authentication(autenticacion))
                            .contentType(MediaType.APPLICATION_JSON).content(cuerpo))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.notificacionesEmail").value(false));
        }
        assertFalse(jdbc.queryForObject(
                "select notificaciones_email from paciente where id = ?", Boolean.class, id));

        mvc.perform(put("/api/usuarios/" + id).with(authentication(autenticacion))
                        .contentType(MediaType.APPLICATION_JSON).content("{\"notificacionesEmail\":true}"))
                .andExpect(status().isOk());
        mvc.perform(get("/api/usuarios/perfil").with(authentication(autenticacion)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.notificacionesEmail").value(true));
    }

    @Test
    void pacienteCreadoPorHibernateTambienTieneCorreoHabilitado() {
        Paciente nuevo = new Paciente();
        nuevo.setDni("39990005");
        nuevo.setNombre("Paciente");
        nuevo.setApellido("Prueba");
        nuevo.setCorreo("nuevo.orm@pruebas.medisync.uy");
        new TransactionTemplate(transacciones).executeWithoutResult(estado -> {
            jdbc.queryForObject("select set_config('app.actor_sistema', 'FIXTURE_TEST', true)", String.class);
            repositorioUsuarios.saveAndFlush(nuevo);
        });
        pacientes.add(nuevo.getId());

        assertTrue(jdbc.queryForObject(
                "select notificaciones_email from paciente where id = ?", Boolean.class, nuevo.getId()));
    }

    private void comprobarSinRegistro(long id) {
        Map<String, Object> fila = fila(id);
        assertNull(fila.get("auth_id"));
        assertFalse((Boolean) fila.get("registrado"));
        assertFalse((Boolean) fila.get("activo"));
        assertEquals("padron.aislado@pruebas.medisync.uy", fila.get("email"));
    }

    private void comprobarCompensacion() {
        UUID id = cuentas.getFirst();
        verify(auth).eliminarCuenta(id);
        assertEquals(0, AUTH.queryForObject("select count(*) from auth.users where id = ?", Integer.class, id));
    }

    private long paciente(String ci, String correo) {
        long[] id = new long[1];
        comoSistema(jdbc, db -> {
            id[0] = db.queryForObject("""
                    insert into public.usuario(ci, nombre, apellido, email, activo, tipo)
                    values (?, 'Paciente del padrón', 'Prueba', ?, false, 'PACIENTE') returning id
                    """, Long.class, ci, correo);
            db.update("insert into public.paciente(id, registrado) values (?, false)", id[0]);
        });
        pacientes.add(id[0]);
        return id[0];
    }

    private Map<String, Object> fila(long id) {
        return jdbc.queryForMap("select u.*, p.registrado from usuario u join paciente p on p.id = u.id where u.id = ?", id);
    }

    private RegistroPacienteRequest solicitud() {
        return new RegistroPacienteRequest(CI, CORREO, "Clave-Test-2026", true);
    }

    private String json(String ci, String correo) {
        return "{\"ci\":\"%s\",\"email\":\"%s\",\"password\":\"Clave-Test-2026\",\"aceptaPrivacidad\":true}"
                .formatted(ci, correo);
    }
}
