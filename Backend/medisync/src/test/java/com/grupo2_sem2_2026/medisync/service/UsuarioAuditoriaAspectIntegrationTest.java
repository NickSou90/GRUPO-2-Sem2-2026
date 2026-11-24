package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.config.ActorSistema;
import com.grupo2_sem2_2026.medisync.config.AuditoriaTransaccionConfig;
import com.grupo2_sem2_2026.medisync.config.UsuarioAuditoriaAspect;
import com.grupo2_sem2_2026.medisync.dto.AltaEspecialidadRequest;
import com.grupo2_sem2_2026.medisync.dto.ReporteImportacionDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.integration.SupabaseAuthIntegration;
import com.grupo2_sem2_2026.medisync.model.Anuncio;
import com.grupo2_sem2_2026.medisync.model.Funcionario;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import com.grupo2_sem2_2026.medisync.repository.SesionAuthRepository;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.aop.aspectj.annotation.AspectJProxyFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.boot.jdbc.test.autoconfigure.AutoConfigureTestDatabase;
import org.springframework.context.annotation.Import;
import org.springframework.dao.DataAccessException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.security.authentication.AnonymousAuthenticationToken;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.AuthorityUtils;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Service;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.interceptor.BeanFactoryTransactionAttributeSourceAdvisor;
import org.springframework.transaction.support.TransactionTemplate;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;
import org.testcontainers.postgresql.PostgreSQLContainer;

import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.atomic.AtomicBoolean;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;

/**
 * {@link UsuarioAuditoriaAspect} contra un PostgreSQL real: toma el usuario del principal
 * {@link SesionDTO}, lo informa a PostgreSQL dentro de la misma transacción y antes de que el
 * servicio escriba, y el trigger de la migración V5 lo registra. Incluye operaciones reales de
 * {@link CatalogoService} (alta individual y masiva por CSV, que abre una transacción por fila) y
 * de {@link AuthService} (activación de cuenta, sin autenticación).
 *
 * <p>El pool tiene dos conexiones: una transacción {@code REQUIRES_NEW} necesita una segunda mientras
 * la exterior sigue abierta. La reutilización estricta de una única conexión se prueba en
 * {@code AuditoriaTriggerIntegrationTest}. Si no hay Docker, la clase se omite.</p>
 */
@DataJpaTest(properties = {
        "spring.jpa.hibernate.ddl-auto=validate",
        "spring.datasource.hikari.maximum-pool-size=2"
})
@AutoConfigureTestDatabase(replace = AutoConfigureTestDatabase.Replace.NONE)
@Testcontainers(disabledWithoutDocker = true)
@Transactional(propagation = Propagation.NOT_SUPPORTED)
@Import({
        AuditoriaTransaccionConfig.class, UsuarioAuditoriaAspect.class,
        UsuarioAuditoriaAspectIntegrationTest.ServicioDePrueba.class,
        UsuarioAuditoriaAspectIntegrationTest.ServicioInternoDePrueba.class,
        CatalogoService.class, CsvImportService.class, ProcesadorEspecialidadesCsv.class,
        ProcesadorPacientesCsv.class, ProcesadorConsultoriosCsv.class, AuthService.class,
        GuardadorDeAnuncios.class
})
class UsuarioAuditoriaAspectIntegrationTest {

    @Container
    static final PostgreSQLContainer POSTGRES = new PostgreSQLContainer("postgres:17-alpine")
            .withInitScript("db/supabase-stub.sql");

    @DynamicPropertySource
    static void datasource(DynamicPropertyRegistry registry) {
        registry.add("spring.datasource.url", POSTGRES::getJdbcUrl);
        registry.add("spring.datasource.username", POSTGRES::getUsername);
        registry.add("spring.datasource.password", POSTGRES::getPassword);
        // Flyway usa conexiones propias y no consume las del pool de la aplicación
        registry.add("spring.flyway.url", POSTGRES::getJdbcUrl);
        registry.add("spring.flyway.user", POSTGRES::getUsername);
        registry.add("spring.flyway.password", POSTGRES::getPassword);
    }

    private static final String LEER_ACTOR_USUARIO = "select coalesce(current_setting('app.usuario_id', true), '')";

    @Autowired
    private JdbcTemplate jdbc;
    @Autowired
    private PlatformTransactionManager transactionManager;
    @Autowired
    private ServicioDePrueba servicio;
    @Autowired
    private CatalogoService catalogoService;
    @Autowired
    private AuthService authService;
    @Autowired
    private GuardadorDeAnuncios guardadorDeAnuncios;
    @Autowired
    private UsuarioRepository usuarioRepository;
    @Autowired
    private UsuarioAuditoriaAspect aspecto;
    @Autowired
    private BeanFactoryTransactionAttributeSourceAdvisor asesorDeTransacciones;
    @MockitoBean
    private SupabaseAuthIntegration supabaseAuthIntegration;
    @MockitoBean
    private NotificacionService notificacionService;
    @MockitoBean
    private EnlacesFront enlacesFront;
    @MockitoBean
    private SesionAuthRepository sesionAuthRepository;
    @MockitoBean
    private DosPasosService dosPasosService;

    private long actor;

    @BeforeEach
    void prepararDatos() {
        SecurityContextHolder.clearContext();
        // TRUNCATE no dispara los triggers por fila
        jdbc.execute("truncate public.auditoria, public.usuario, public.especialidad, public.consultorio cascade");
        jdbc.execute("truncate auth.users cascade");
        actor = new TransactionTemplate(transactionManager).execute(estado -> {
            jdbc.queryForObject("select set_config('app.actor_sistema', 'FIXTURE_TEST', true)", String.class);
            long id = jdbc.queryForObject("insert into usuario (ci, nombre, apellido, email, tipo) "
                    + "values ('39900001', 'A', 'B', 'admin@test.local', 'ADMINISTRADOR') returning id", Long.class);
            jdbc.update("insert into administrador (id) values (?)", id);
            return id;
        });
        jdbc.update("delete from public.auditoria");
        autenticarComo(String.valueOf(actor));
    }

    @AfterEach
    void limpiarContextoDeSeguridad() {
        SecurityContextHolder.clearContext();
    }

    // ------------------------------------------------------ orden y transacción

    @Test
    void elAspectoCorreDentroDeLaTransaccionYAntesDelCuerpoDelServicio() {
        assertEquals(UsuarioAuditoriaAspect.ORDEN_TRANSACCION, asesorDeTransacciones.getOrder());
        assertTrue(UsuarioAuditoriaAspect.ORDEN > UsuarioAuditoriaAspect.ORDEN_TRANSACCION,
                "un orden mayor es más interno: la transacción debe abrirse primero");

        assertEquals(String.valueOf(actor), servicio.actorAlEntrar());
    }

    @Test
    void unaOperacionDeSoloLecturaNoEstableceActor() {
        assertEquals("", servicio.actorEnLectura());
    }

    @Test
    void sinTransaccionActivaElAspectoFallaYElMetodoNoSeEjecuta() {
        AtomicBoolean ejecutado = new AtomicBoolean();
        AspectJProxyFactory fabrica = new AspectJProxyFactory(new ServicioSinTransaccionDePrueba(ejecutado));
        fabrica.setProxyTargetClass(true);
        fabrica.addAspect(aspecto);
        ServicioSinTransaccionDePrueba proxy = fabrica.getProxy();

        IllegalStateException error = assertThrows(IllegalStateException.class, proxy::escribir);

        assertTrue(error.getMessage().contains("transacción activa"));
        assertFalse(ejecutado.get());
    }

    // ----------------------------------------------------------- actor del usuario

    @Test
    void elActorEsElUsuarioIdInternoDelPrincipalYNoUnValorDeOtraFuente() {
        servicio.insertarEspecialidad("Cardiología");

        Map<String, Object> fila = jdbc.queryForMap("select * from public.auditoria");
        assertEquals(actor, fila.get("usuario_id"));
        assertEquals("USUARIO", fila.get("tipo_actor"));
    }

    @Test
    void unUsuarioIdQueNoEsUnEnteroPositivoImpideLaOperacionYNoSeEscribeNada() {
        for (String invalido : new String[] {"abc", "0", "-3", "", null, UUID.randomUUID().toString()}) {
            autenticarComo(invalido);
            assertThrows(IllegalStateException.class, () -> servicio.insertarEspecialidad("Cardiología"),
                    "usuarioId " + invalido);
        }
        assertEquals(0, cuenta("especialidad"));
        assertEquals(0, cuenta("auditoria"));
    }

    @Test
    void sinAutenticacionOConUnPrincipalQueNoEsUnaSesionLaEscrituraSeRechaza() {
        SecurityContextHolder.clearContext();
        assertThrows(DataAccessException.class, () -> servicio.insertarEspecialidad("Cardiología"));

        SecurityContextHolder.getContext().setAuthentication(new AnonymousAuthenticationToken(
                "clave", "anonymousUser", AuthorityUtils.createAuthorityList("ROLE_ANONYMOUS")));
        assertThrows(DataAccessException.class, () -> servicio.insertarEspecialidad("Cardiología"));

        SecurityContextHolder.getContext().setAuthentication(UsernamePasswordAuthenticationToken.authenticated(
                "cualquier-texto", null, List.of(new SimpleGrantedAuthority("ROLE_ADMINISTRADOR"))));
        assertThrows(DataAccessException.class, () -> servicio.insertarEspecialidad("Cardiología"));

        assertEquals(0, cuenta("especialidad"));
        assertEquals(0, cuenta("auditoria"));
    }

    @Test
    void laTransaccionSiguienteSinActorNoHeredaElDelServicioAnterior() {
        servicio.insertarEspecialidad("Cardiología");
        SecurityContextHolder.clearContext();

        assertEquals("", servicio.actorEnLectura());
        assertEquals("", new TransactionTemplate(transactionManager).execute(
                estado -> jdbc.queryForObject(LEER_ACTOR_USUARIO, String.class)));
        assertThrows(DataAccessException.class, () -> servicio.insertarEspecialidad("Neurología"));
        assertEquals(1, cuenta("especialidad"));
    }

    // ------------------------------------------- actor de sistema y anidamiento

    @Test
    void unMetodoDeSistemaSeAuditaComoSistemaAunqueLaPeticionTraigaUnToken() {
        servicio.insertarComoSistema("Cardiología");

        Map<String, Object> fila = jdbc.queryForMap("select * from public.auditoria");
        assertEquals("SISTEMA", fila.get("tipo_actor"));
        assertNull(fila.get("usuario_id"));
        assertEquals("PROCESO_DE_PRUEBA", fila.get("proceso_sistema"));
    }

    @Test
    void unaTransaccionNuevaDeSistemaNoHeredaElActorDeLaExterior() {
        servicio.usuarioLlamaASistemaEnTransaccionNueva();

        List<Map<String, Object>> filas = jdbc.queryForList("select * from public.auditoria order by id");
        assertEquals(List.of("USUARIO", "SISTEMA", "USUARIO"), filas.stream().map(f -> f.get("tipo_actor")).toList());
        assertEquals(List.of("A", "B", "C"),
                filas.stream().map(f -> jdbc.queryForObject("select (?::jsonb) ->> 'nombre'", String.class,
                        f.get("datos_nuevos").toString())).toList());
    }

    @Test
    void unMetodoDeSistemaDentroDeLaMismaTransaccionDeUsuarioNoPuedeCambiarElActor() {
        assertThrows(IllegalStateException.class, servicio::usuarioLlamaASistemaEnLaMismaTransaccion);

        assertEquals(0, cuenta("especialidad"), "la transacción completa se revierte");
        assertEquals(0, cuenta("auditoria"));
    }

    @Test
    void laAutoInvocacionQuedaCubiertaPorLaTransaccionExterior() {
        servicio.externoQueSeAutoInvoca();

        List<Map<String, Object>> filas = jdbc.queryForList("select * from public.auditoria");
        assertEquals(2, filas.size());
        assertTrue(filas.stream().allMatch(f -> Long.valueOf(actor).equals(f.get("usuario_id"))));
    }

    // ------------------------------------------------------- servicios reales

    @Test
    void darAltaEspecialidadRegistraAlUsuarioAutenticado() {
        catalogoService.darAltaEspecialidad(new AltaEspecialidadRequest("Dermatología", "Piel", false));

        Map<String, Object> fila = jdbc.queryForMap("select * from public.auditoria");
        assertEquals("especialidad", fila.get("tabla"));
        assertEquals("INSERT", fila.get("operacion"));
        assertEquals(actor, fila.get("usuario_id"));
        assertEquals("Dermatología", jdbc.queryForObject("select (?::jsonb) ->> 'nombre'", String.class,
                fila.get("datos_nuevos").toString()));
    }

    @Test
    void laAltaMasivaPorCsvAuditaCadaFilaConElMismoActorAunqueCadaUnaTengaSuTransaccion() {
        MockMultipartFile csv = new MockMultipartFile("archivo", "especialidades.csv", "text/csv",
                "nombre,descripcion,requierePase\nNeurología,,false\nPediatría,Niños,true\n"
                        .getBytes(StandardCharsets.UTF_8));

        ReporteImportacionDTO reporte = catalogoService.importarEspecialidadesCsv(csv);

        assertEquals(2, reporte.filasDadasDeAlta());
        List<Map<String, Object>> filas = jdbc.queryForList("select * from public.auditoria");
        assertEquals(2, filas.size());
        assertTrue(filas.stream().allMatch(f -> Long.valueOf(actor).equals(f.get("usuario_id"))
                && "especialidad".equals(f.get("tabla"))));
    }

    @Test
    void laAltaMasivaSinSesionNoGuardaNada() {
        SecurityContextHolder.clearContext();
        MockMultipartFile csv = new MockMultipartFile("archivo", "especialidades.csv", "text/csv",
                "nombre,descripcion,requierePase\nNeurología,,false\n".getBytes(StandardCharsets.UTF_8));

        assertThrows(DataAccessException.class, () -> catalogoService.importarEspecialidadesCsv(csv));

        assertEquals(0, cuenta("especialidad"));
        assertEquals(0, cuenta("auditoria"));
    }

    @Test
    void publicarUnAnuncioGuardaEnUnaTransaccionDeServicioConElFuncionarioComoActor() {
        long funcionario = new TransactionTemplate(transactionManager).execute(estado -> {
            jdbc.queryForObject("select set_config('app.actor_sistema', 'FIXTURE_TEST', true)", String.class);
            long id = jdbc.queryForObject("insert into usuario (ci, nombre, apellido, email, tipo) "
                    + "values ('39900010', 'F', 'G', 'cartelera@test.local', 'FUNCIONARIO') returning id", Long.class);
            jdbc.update("insert into funcionario (id) values (?)", id);
            return id;
        });
        jdbc.update("delete from public.auditoria");
        autenticarComo(String.valueOf(funcionario));
        Anuncio anuncio = new Anuncio();
        anuncio.setTitulo("Vacunación");
        anuncio.setRutasImagen(new java.util.HashSet<>(List.of("carpeta/0.png")));
        anuncio.setFuncionario((Funcionario) usuarioRepository.findById(funcionario).orElseThrow());

        guardadorDeAnuncios.guardar(anuncio);

        assertEquals(List.of("anuncio", "anuncio_imagen"), jdbc.queryForList(
                "select tabla from public.auditoria order by id", String.class));
        assertEquals(2, cuenta("auditoria where usuario_id = " + funcionario + " and operacion = 'INSERT'"));
    }

    @Test
    void laActivacionDeCuentaSinAutenticacionSeAuditaComoProcesoDelSistema() {
        UUID authId = UUID.randomUUID();
        long funcionario = new TransactionTemplate(transactionManager).execute(estado -> {
            jdbc.queryForObject("select set_config('app.actor_sistema', 'FIXTURE_TEST', true)", String.class);
            jdbc.update("insert into auth.users (id) values (?)", authId);
            long id = jdbc.queryForObject("insert into usuario (ci, nombre, apellido, email, tipo, auth_id, activo) "
                    + "values ('39900009', 'F', 'G', 'func@test.local', 'FUNCIONARIO', ?, false) returning id",
                    Long.class, authId);
            jdbc.update("insert into funcionario (id) values (?)", id);
            return id;
        });
        jdbc.update("delete from public.auditoria");
        SecurityContextHolder.clearContext();
        when(supabaseAuthIntegration.verificarTokenActivacion(any()))
                .thenReturn(new SupabaseAuthIntegration.SesionDeCodigo("token-de-acceso", authId));

        authService.activarCuenta("enlace", "secreto-largo");

        Map<String, Object> fila = jdbc.queryForMap("select * from public.auditoria");
        assertEquals("usuario", fila.get("tabla"));
        assertEquals("UPDATE", fila.get("operacion"));
        assertEquals("SISTEMA", fila.get("tipo_actor"));
        assertNull(fila.get("usuario_id"));
        assertEquals("ACTIVACION_CUENTA", fila.get("proceso_sistema"));
        assertEquals("{\"id\": " + funcionario + "}", fila.get("fila_id").toString());
        assertEquals(Boolean.TRUE, jdbc.queryForObject("select activo from usuario where id = ?", Boolean.class, funcionario));
    }

    // ------------------------------------------------------------ utilidades

    private void autenticarComo(String usuarioId) {
        SesionDTO sesion = new SesionDTO("token", null, usuarioId, "admin@test.local", "A B", Perfil.ADMINISTRADOR);
        SecurityContextHolder.getContext().setAuthentication(UsernamePasswordAuthenticationToken.authenticated(
                sesion, null, List.of(new SimpleGrantedAuthority("ROLE_ADMINISTRADOR"))));
    }

    private int cuenta(String desdeDonde) {
        return jdbc.queryForObject("select count(*) from public." + desdeDonde, Integer.class);
    }

    // ----------------------------------------- servicios de prueba (paquete service)

    /** Servicio transaccional de prueba: su paquete lo incluye en el pointcut del aspecto. */
    @Service
    public static class ServicioDePrueba {

        private final JdbcTemplate jdbc;
        private final ServicioInternoDePrueba interno;

        public ServicioDePrueba(JdbcTemplate jdbc, ServicioInternoDePrueba interno) {
            this.jdbc = jdbc;
            this.interno = interno;
        }

        @Transactional
        public String actorAlEntrar() {
            return jdbc.queryForObject(LEER_ACTOR_USUARIO, String.class);
        }

        @Transactional(readOnly = true)
        public String actorEnLectura() {
            return jdbc.queryForObject(LEER_ACTOR_USUARIO, String.class);
        }

        @Transactional
        public void insertarEspecialidad(String nombre) {
            insertar(jdbc, nombre);
        }

        @Transactional
        @ActorSistema("PROCESO_DE_PRUEBA")
        public void insertarComoSistema(String nombre) {
            insertar(jdbc, nombre);
        }

        @Transactional
        public void usuarioLlamaASistemaEnTransaccionNueva() {
            insertar(jdbc, "A");
            interno.insertarComoSistemaEnTransaccionNueva("B");
            insertar(jdbc, "C");
        }

        @Transactional
        public void usuarioLlamaASistemaEnLaMismaTransaccion() {
            insertar(jdbc, "A");
            interno.insertarComoSistemaEnLaMismaTransaccion("B");
        }

        @Transactional
        public void externoQueSeAutoInvoca() {
            insertar(jdbc, "A");
            this.internoDeLaMismaClase();
        }

        @Transactional
        public void internoDeLaMismaClase() {
            insertar(jdbc, "B");
        }
    }

    /** Segundo bean, para que las llamadas crucen el proxy como las de un servicio real. */
    @Service
    public static class ServicioInternoDePrueba {

        private final JdbcTemplate jdbc;

        public ServicioInternoDePrueba(JdbcTemplate jdbc) {
            this.jdbc = jdbc;
        }

        @Transactional(propagation = Propagation.REQUIRES_NEW)
        @ActorSistema("PROCESO_DE_PRUEBA")
        public void insertarComoSistemaEnTransaccionNueva(String nombre) {
            insertar(jdbc, nombre);
        }

        @Transactional
        @ActorSistema("PROCESO_DE_PRUEBA")
        public void insertarComoSistemaEnLaMismaTransaccion(String nombre) {
            insertar(jdbc, nombre);
        }
    }

    /** Método con {@code @Transactional} que se invoca sin el interceptor de transacciones. */
    public static class ServicioSinTransaccionDePrueba {

        private final AtomicBoolean ejecutado;

        public ServicioSinTransaccionDePrueba(AtomicBoolean ejecutado) {
            this.ejecutado = ejecutado;
        }

        @Transactional
        public void escribir() {
            ejecutado.set(true);
        }
    }

    private static void insertar(JdbcTemplate jdbc, String nombre) {
        jdbc.update("insert into especialidad (nombre, requiere_pase) values (?, false)", nombre);
    }
}
