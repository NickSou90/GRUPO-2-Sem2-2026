package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.AntecedentePaciente;
import com.grupo2_sem2_2026.medisync.model.Consulta;
import com.grupo2_sem2_2026.medisync.model.EstadoReserva;
import com.grupo2_sem2_2026.medisync.model.Notificacion;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.model.TipoAntecedente;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import org.hibernate.Hibernate;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.boot.jdbc.test.autoconfigure.AutoConfigureTestDatabase;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;
import org.testcontainers.postgresql.PostgreSQLContainer;

import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * Consultas y restricciones del backend contra un PostgreSQL real y descartable (Testcontainers):
 * listados y detalles de RF-09 a RF-13, hora de los turnos, y unicidad de cédula y correo.
 * las migraciones Flyway arman el esquema, Hibernate lo valida contra las entidades y las
 * consultas corren con datos. Los mocks no pueden detectar errores propios de PostgreSQL,
 * por ejemplo el de tipo de parámetro que dan los filtros de fecha sin {@code cast}.
 *
 * <p>No usa la base de Supabase ni credenciales: el datasource se pisa con el del
 * contenedor. Si no hay Docker, la clase se omite y la suite sigue en verde.</p>
 */
@DataJpaTest(properties = "spring.jpa.hibernate.ddl-auto=validate")
@AutoConfigureTestDatabase(replace = AutoConfigureTestDatabase.Replace.NONE)
@Testcontainers(disabledWithoutDocker = true)
class PostgresIntegrationTest {

    @Container
    static final PostgreSQLContainer POSTGRES = new PostgreSQLContainer("postgres:17-alpine")
            .withInitScript("db/supabase-stub.sql");

    @DynamicPropertySource
    static void datasource(DynamicPropertyRegistry registry) {
        registry.add("spring.datasource.url", POSTGRES::getJdbcUrl);
        registry.add("spring.datasource.username", POSTGRES::getUsername);
        registry.add("spring.datasource.password", POSTGRES::getPassword);
    }

    private static final LocalDate NOV_02 = LocalDate.of(2026, 11, 2);
    private static final LocalDate NOV_04 = LocalDate.of(2026, 11, 4);
    private static final LocalDate NOV_09 = LocalDate.of(2026, 11, 9);
    private static final LocalDate NOV_16 = LocalDate.of(2026, 11, 16);

    @Autowired
    private JdbcTemplate jdbc;
    @Autowired
    private ReservaRepository reservaRepository;
    @Autowired
    private ConsultaRepository consultaRepository;
    @Autowired
    private UsuarioRepository usuarioRepository;
    @Autowired
    private TurnoRepository turnoRepository;
    @Autowired
    private NotificacionRepository notificacionRepository;
    @Autowired
    private PaseRepository paseRepository;
    @Autowired
    private AntecedentePacienteRepository antecedenteRepository;

    private long pacienteA;
    private long pacienteB;
    private long especialidadGeneral;
    private long especialidadCardiologia;
    /** reservas de A: r2 y r9 y r16 en Medicina General, r4 en Cardiología (r16 cancelada). */
    private long r02;
    private long r04;
    private long r09;
    private long r16;
    private long reservaDeB;
    private long consultaR02;
    private long consultaR04;
    private long consultaR09;
    private long consultaDeB;

    @BeforeEach
    void cargarDatos() {
        // la auditoría (V5) rechaza escrituras sin actor: los datos de prueba son del sistema
        jdbc.queryForObject("select set_config('app.actor_sistema', 'FIXTURE_TEST', true)", String.class);
        pacienteA = nuevoPaciente("39900001", "a");
        pacienteB = nuevoPaciente("39900002", "b");
        long turnoGeneral = turno("LUNES");
        long turnoCardiologia = turno("MIERCOLES");
        especialidadGeneral = jdbc.queryForObject(
                "select id_especialidad from turno_semanal where id = ?", Long.class, turnoGeneral);
        especialidadCardiologia = jdbc.queryForObject(
                "select id_especialidad from turno_semanal where id = ?", Long.class, turnoCardiologia);

        r02 = reserva(pacienteA, turnoGeneral, NOV_02, 1, "RESERVADO");
        r04 = reserva(pacienteA, turnoCardiologia, NOV_04, 1, "RESERVADO");
        r09 = reserva(pacienteA, turnoGeneral, NOV_09, 1, "RESERVADO");
        r16 = reserva(pacienteA, turnoGeneral, NOV_16, 1, "CANCELADO");
        reservaDeB = reserva(pacienteB, turnoGeneral, NOV_02, 2, "RESERVADO");

        consultaR02 = consulta(r02, "Control general");
        consultaR04 = consulta(r04, "Hipertensión leve");
        consultaR09 = consulta(r09, "Lumbalgia mecánica");
        consultaDeB = consulta(reservaDeB, "Ajena");
    }

    // ---------------------------------------------------------------- RF-10

    @Test
    void historialDeReservasOrdenaFiltraPorFechaYEspecialidadYAislaAlPaciente() {
        assertEquals(List.of(r16, r09, r04, r02), idsReservas(null, null, null, Sort.Direction.DESC));
        assertEquals(List.of(r02, r04, r09, r16), idsReservas(null, null, null, Sort.Direction.ASC));

        assertEquals(List.of(r02, r09, r16),
                idsReservas(especialidadGeneral, null, null, Sort.Direction.ASC));
        assertEquals(List.of(r04), idsReservas(especialidadCardiologia, null, null, Sort.Direction.ASC));
        assertEquals(List.of(), idsReservas(-1L, null, null, Sort.Direction.ASC));

        // las fechas son inclusivas y se pueden dar de a una
        assertEquals(List.of(r02, r04, r09), idsReservas(null, NOV_02, NOV_09, Sort.Direction.ASC));
        assertEquals(List.of(r04, r09, r16), idsReservas(null, NOV_04, null, Sort.Direction.ASC));
        assertEquals(List.of(r02, r04), idsReservas(null, null, NOV_04, Sort.Direction.ASC));
        assertEquals(List.of(r04), idsReservas(null, NOV_04, NOV_04, Sort.Direction.ASC));
        assertEquals(List.of(r09, r16),
                idsReservas(especialidadGeneral, NOV_04, null, Sort.Direction.ASC));

        // la reserva de B no aparece nunca en la lista de A
        assertTrue(idsReservas(null, null, null, Sort.Direction.ASC).stream().noneMatch(id -> id == reservaDeB));
    }

    @Test
    void historialDeReservasPaginaYCuentaElTotalDelFiltro() {
        Pageable primera = PageRequest.of(0, 2, orden(Sort.Direction.ASC, "fecha", "hora", "id"));
        Pageable segunda = PageRequest.of(1, 2, orden(Sort.Direction.ASC, "fecha", "hora", "id"));

        Page<ReservaOrden> pagina1 = reservaRepository.buscarReservasDelPaciente(pacienteA, null, null, null, primera);
        Page<ReservaOrden> pagina2 = reservaRepository.buscarReservasDelPaciente(pacienteA, null, null, null, segunda);

        assertEquals(4, pagina1.getTotalElements());
        assertEquals(List.of(r02, r04), ids(pagina1));
        assertEquals(List.of(r09, r16), ids(pagina2));
        assertEquals(3, reservaRepository.buscarReservasDelPaciente(
                pacienteA, null, NOV_02, NOV_09, primera).getTotalElements());
    }

    // ---------------------------------------------------------------- RF-11

    @Test
    void detalleDeReservaTraeTurnoMedicoYConsultorioYSoloLoVeSuDueno() {
        ReservaOrden detalle = reservaRepository.buscarDetalleDelPaciente(r02, pacienteA).orElseThrow();

        assertTrue(Hibernate.isInitialized(detalle.getTurno().getMedico()));
        assertEquals("Bruno", detalle.getTurno().getMedico().getNombre());
        assertEquals(1, detalle.getTurno().getConsultorio().getNumero());
        assertEquals("Medicina General", detalle.getTurno().getEspecialidad().getNombre());
        assertEquals(NOV_02, detalle.getFecha());
        assertTrue(reservaRepository.buscarDetalleDelPaciente(r02, pacienteB).isEmpty());
        assertTrue(reservaRepository.buscarDetalleDelPaciente(reservaDeB, pacienteA).isEmpty());
        assertTrue(reservaRepository.buscarDetalleDelPaciente(-1L, pacienteA).isEmpty());
    }

    // ---------------------------------------------------------------- RF-09

    @Test
    void bloqueoParaCancelarSoloTomaLaReservaDelPropioPaciente() {
        assertTrue(reservaRepository.bloquearReservaParaCancelacion(r02, pacienteA).isPresent());
        assertTrue(reservaRepository.bloquearReservaParaCancelacion(r02, pacienteB).isEmpty());
        assertTrue(reservaRepository.bloquearReservaParaCancelacion(-1L, pacienteA).isEmpty());
    }

    // ---------------------------------------------------------------- RF-12

    @Test
    void historiaClinicaOrdenaPorFechaDeLaReservaFiltraYAislaAlPaciente() {
        assertEquals(List.of(consultaR09, consultaR04, consultaR02),
                idsConsultas(null, null, null, Sort.Direction.DESC));
        assertEquals(List.of(consultaR02, consultaR04, consultaR09),
                idsConsultas(null, null, null, Sort.Direction.ASC));
        assertEquals(List.of(consultaR02, consultaR09),
                idsConsultas(especialidadGeneral, null, null, Sort.Direction.ASC));
        assertEquals(List.of(consultaR04),
                idsConsultas(especialidadCardiologia, null, null, Sort.Direction.ASC));
        assertEquals(List.of(consultaR02, consultaR04),
                idsConsultas(null, NOV_02, NOV_04, Sort.Direction.ASC));
        assertEquals(List.of(consultaR04, consultaR09), idsConsultas(null, NOV_04, null, Sort.Direction.ASC));
        assertEquals(List.of(consultaR02), idsConsultas(null, null, NOV_02, Sort.Direction.ASC));
        assertEquals(List.of(), idsConsultas(-1L, null, null, Sort.Direction.ASC));
        assertTrue(idsConsultas(null, null, null, Sort.Direction.ASC).stream().noneMatch(id -> id == consultaDeB));
    }

    @Test
    void historiaClinicaPaginaYCuentaElTotalDelFiltro() {
        Pageable primera = PageRequest.of(0, 2, orden(Sort.Direction.ASC, "reserva.fecha", "reserva.hora", "id"));
        Pageable segunda = PageRequest.of(1, 2, orden(Sort.Direction.ASC, "reserva.fecha", "reserva.hora", "id"));

        Page<Consulta> pagina1 = consultaRepository.buscarHistoriaDelPaciente(pacienteA, null, null, null, primera);
        Page<Consulta> pagina2 = consultaRepository.buscarHistoriaDelPaciente(pacienteA, null, null, null, segunda);

        assertEquals(3, pagina1.getTotalElements());
        assertEquals(List.of(consultaR02, consultaR04), pagina1.map(Consulta::getId).getContent());
        assertEquals(List.of(consultaR09), pagina2.map(Consulta::getId).getContent());
    }

    // ---------------------------------------------------------------- RF-13

    @Test
    void detalleDeConsultaTraeMedicoYEspecialidadYSoloLoVeSuDueno() {
        Consulta detalle = consultaRepository.buscarDetalleDelPaciente(consultaR04, pacienteA).orElseThrow();

        assertEquals("Hipertensión leve", detalle.getDiagnostico());
        assertEquals("Cardiología", detalle.getReserva().getTurno().getEspecialidad().getNombre());
        assertEquals("Bruno", detalle.getReserva().getTurno().getMedico().getNombre());
        assertTrue(consultaRepository.buscarDetalleDelPaciente(consultaR04, pacienteB).isEmpty());
        assertTrue(consultaRepository.buscarDetalleDelPaciente(consultaDeB, pacienteA).isEmpty());
        assertTrue(consultaRepository.buscarDetalleDelPaciente(-1L, pacienteA).isEmpty());
    }

    // ---------------------------------------------------------------- RF-14

    @Test
    void pacientesDelTurnoSalenPorHoraYNumeroSinLasCanceladas() {
        long turno = turno("LUNES");
        jdbc.update("update reserva_orden set hora = '10:00' where id = ?", r02);
        long antes = reserva(pacienteB, turno, NOV_02, 3, "RESERVADO");
        long cancelada = reserva(pacienteB, turno, NOV_02, 4, "CANCELADO");

        List<Long> listado = reservaRepository.buscarActivasPorTurnoYFecha(turno, NOV_02).stream()
                .map(ReservaOrden::getId).toList();

        // r02 tiene el número 1 pero la hora más tardía; reservaDeB y antes empatan a las 09:00
        assertEquals(List.of(reservaDeB, antes, r02), listado);
        assertFalse(listado.contains(cancelada));
    }

    @Test
    void elMedicoAccedeALosPacientesQueReservaronConElSalvoCanceladas() {
        long medico = jdbc.queryForObject(
                "select id_medico from turno_semanal where id = ?", Long.class, turno("LUNES"));

        // cualquier reserva no cancelada, de cualquier fecha y emitida o no
        assertTrue(reservaRepository.pacienteReservoConMedico(medico, pacienteA));
        assertTrue(reservaRepository.pacienteReservoConMedico(medico, pacienteB));
        assertFalse(reservaRepository.pacienteReservoConMedico(-1L, pacienteA));

        // con todas sus reservas canceladas deja de ser su paciente
        jdbc.update("update reserva_orden set estado = 'CANCELADO' where id_paciente = ?", pacienteB);
        assertFalse(reservaRepository.pacienteReservoConMedico(medico, pacienteB));
    }

    @Test
    void detalleParaElMedicoTraeLaConsultaConSuPaciente() {
        Consulta detalle = consultaRepository.buscarDetalle(consultaDeB).orElseThrow();

        assertEquals("Ajena", detalle.getDiagnostico());
        assertEquals(pacienteB, detalle.getReserva().getPaciente().getId());
        assertEquals("Medicina General", detalle.getReserva().getTurno().getEspecialidad().getNombre());
        assertTrue(consultaRepository.buscarDetalle(-1L).isEmpty());
    }

    // ---------------------------------------------------------------- CU 5.2 «Otorgar pase»

    @Test
    void consultasRealizadasDelMedicoFiltranPorPacienteYPorDia() {
        long medico = jdbc.queryForObject(
                "select id_medico from turno_semanal where id = ?", Long.class, turno("LUNES"));

        // de la más reciente a la más vieja; en el mismo día y hora, la última registrada primero
        assertEquals(List.of(consultaR09, consultaR04, consultaDeB, consultaR02), realizadas(medico, null, null));
        // por nombre (sin distinguir mayúsculas) o por cédula, completa o en parte
        assertEquals(List.of(consultaDeB), realizadas(medico, "Paciente B", null));
        assertEquals(List.of(consultaDeB), realizadas(medico, "399.000-02", null));
        assertEquals(List.of(consultaR09, consultaR04, consultaR02), realizadas(medico, "00001", null));
        assertEquals(4, realizadas(medico, "paciente", null).size());
        // los comodines de LIKE se buscan literalmente
        assertEquals(List.of(), realizadas(medico, "%", null));
        // por día, y combinados
        assertEquals(List.of(consultaDeB, consultaR02), realizadas(medico, null, NOV_02));
        assertEquals(List.of(consultaR02), realizadas(medico, "paciente a", NOV_02));
        // solo las del médico
        assertEquals(List.of(), realizadas(-1L, null, null));
    }

    @Test
    void consultasRealizadasDelMedicoSeOrdenanPorFechaOPorPaciente() {
        long medico = jdbc.queryForObject(
                "select id_medico from turno_semanal where id = ?", Long.class, turno("LUNES"));

        // por fecha, de la más vieja a la más reciente
        assertEquals(List.of(consultaR02, consultaDeB, consultaR04, consultaR09),
                realizadasOrdenadas(medico, orden(Sort.Direction.ASC, "reserva.fecha", "reserva.hora", "id")));
        // por paciente (nombre y apellido) y, dentro de cada paciente, de la más reciente a la más vieja
        Sort recientesPrimero = orden(Sort.Direction.DESC, "reserva.fecha", "reserva.hora", "id");
        assertEquals(List.of(consultaR09, consultaR04, consultaR02, consultaDeB),
                realizadasOrdenadas(medico, orden(Sort.Direction.ASC, "reserva.paciente.nombre",
                        "reserva.paciente.apellido").and(recientesPrimero)));
        assertEquals(List.of(consultaDeB, consultaR09, consultaR04, consultaR02),
                realizadasOrdenadas(medico, orden(Sort.Direction.DESC, "reserva.paciente.nombre",
                        "reserva.paciente.apellido").and(recientesPrimero)));
    }

    @Test
    void crearConsultaListaSoloLasEmitidasDelDiaSinConsulta() {
        long medico = jdbc.queryForObject(
                "select id_medico from turno_semanal where id = ?", Long.class, turno("LUNES"));
        long funcionario = jdbc.queryForObject("select id from funcionario limit 1", Long.class);
        long delDia = reserva(pacienteB, turno("LUNES"), NOV_09, 2, "RESERVADO");
        long anterior = reserva(pacienteB, turno("LUNES"), NOV_02, 3, "RESERVADO");
        jdbc.update("update reserva_orden set estado = 'EMITIDO', id_funcionario = ? where id in (?, ?, ?)",
                funcionario, delDia, anterior, r09);

        // r09 ya tiene consulta y la del 2/11 es de otro día: solo queda la del día
        assertEquals(List.of(delDia), reservaRepository.buscarEmitidasSinConsultaDelMedico(medico, NOV_09)
                .stream().map(ReservaOrden::getId).toList());
    }

    @Test
    void unaConsultaPuedeOriginarVariosPases() {
        long pase1 = pase(consultaR02, especialidadCardiologia);
        long pase2 = pase(consultaR02, especialidadGeneral);
        pase(consultaR04, especialidadCardiologia);

        assertEquals(List.of(pase1, pase2), paseRepository.buscarDeConsulta(consultaR02).stream()
                .map(com.grupo2_sem2_2026.medisync.model.Pase::getId).toList());
        List<Object[]> cantidades = paseRepository.contarPorConsulta(List.of(consultaR02, consultaR09));
        assertEquals(1, cantidades.size());
        assertEquals(consultaR02, cantidades.get(0)[0]);
        assertEquals(2L, ((Number) cantidades.get(0)[1]).longValue());
    }

    private List<Long> realizadas(long medico, String paciente, LocalDate dia) {
        return consultaRepository.buscarRealizadasDelMedico(medico, paciente, dia,
                        PageRequest.of(0, 50, orden(Sort.Direction.DESC, "reserva.fecha", "reserva.hora", "id")))
                .map(Consulta::getId).getContent();
    }

    @Test
    void pendientesDeEmisionSeOrdenanPorPacienteOPorMedico() {
        // Los órdenes que manda la pantalla «Emitir orden» en el parámetro sort.
        Sort porPacienteDesc = orden(Sort.Direction.DESC, "paciente.nombre", "paciente.apellido", "hora");
        Sort porPacienteAsc = orden(Sort.Direction.ASC, "paciente.nombre", "paciente.apellido", "hora");
        Sort porMedico = orden(Sort.Direction.ASC, "turno.medico.nombre", "turno.medico.apellido", "hora");

        assertEquals(List.of(reservaDeB, r02), pendientesDel(NOV_02, porPacienteDesc));
        assertEquals(List.of(r02, reservaDeB), pendientesDel(NOV_02, porPacienteAsc));
        assertEquals(2, pendientesDel(NOV_02, porMedico).size());
    }

    private List<Long> pendientesDel(LocalDate fecha, Sort orden) {
        return reservaRepository.buscarPendientesDeEmision(fecha, null, null, null, null, PageRequest.of(0, 50, orden))
                .map(ReservaOrden::getId).getContent().stream()
                .filter(id -> id == r02 || id == reservaDeB)
                .toList();
    }

    private List<Long> realizadasOrdenadas(long medico, Sort orden) {
        return consultaRepository.buscarRealizadasDelMedico(medico, null, null, PageRequest.of(0, 50, orden))
                .map(Consulta::getId).getContent();
    }

    private long pase(long consulta, long especialidad) {
        return jdbc.queryForObject("""
                insert into pase (fecha_validez, id_consulta, id_paciente, id_especialidad)
                select date '2027-01-31', c.id, r.id_paciente, ? from consulta c
                join reserva_orden r on r.id = c.id_reserva where c.id = ?
                returning id
                """, Long.class, especialidad, consulta);
    }

    // ---------------------------------------------------------------- RF-18

    @Test
    void turnosDelMedicoFiltranPorReservasDeLaFechaOdeTodasLasFechas() {
        long lunes = turno("LUNES");
        long miercoles = turno("MIERCOLES");
        long medico = jdbc.queryForObject("select id_medico from turno_semanal where id = ?", Long.class, lunes);

        // sin fecha: el lunes tiene 3 activas (r02, r09, reservaDeB) y el miércoles 1; r16 está cancelada
        assertEquals(List.of(lunes), turnosDelMedico(medico, 2, null, null));
        assertEquals(List.of(miercoles), turnosDelMedico(medico, null, 1, null));
        assertEquals(List.of(lunes, miercoles), turnosDelMedico(medico, null, null, null));
        assertEquals(3L, reservaRepository.contarReservasActivasDelTurno(lunes));

        // con fecha: solo cuenta ese día
        assertEquals(List.of(), turnosDelMedico(medico, 2, null, NOV_09));
        assertEquals(List.of(lunes), turnosDelMedico(medico, 1, 1, NOV_09));
        assertEquals(1L, reservaRepository.contarReservasActivas(lunes, NOV_09));

        // la cancelada no cuenta
        assertEquals(List.of(), turnosDelMedico(medico, 1, null, NOV_16));
        assertEquals(0L, reservaRepository.contarReservasActivas(lunes, NOV_16));
    }

    // ---------------------------------------------------------------- RF-35

    @Test
    void recordatorioTomaReservasActivasDePacientesActivosSinAvisoPrevio() {
        List<Long> sinFiltrar = idsSinRecordatorio(NOV_02, NOV_16);
        // r16 está cancelada: no entra
        assertEquals(List.of(r02, reservaDeB, r04, r09), sinFiltrar);

        // la fecha acota la búsqueda
        assertEquals(List.of(r04), idsSinRecordatorio(NOV_04, NOV_04));

        // con recordatorio ya enviado sale; un aviso de consulta (sin reserva) no cuenta
        jdbc.update("insert into notificacion (mensaje, id_paciente, id_reserva) values ('Recordatorio', ?, ?)", pacienteA, r04);
        jdbc.update("insert into notificacion (mensaje, id_paciente, id_consulta) values ('Consulta', ?, ?)", pacienteA, consultaR09);
        assertEquals(List.of(r02, reservaDeB, r09), idsSinRecordatorio(NOV_02, NOV_16));
        assertTrue(notificacionRepository.existsByReservaId(r04));
        assertFalse(notificacionRepository.existsByReservaId(r09));

        // un paciente dado de baja no recibe recordatorios
        jdbc.update("update usuario set activo = false where id = ?", pacienteB);
        assertEquals(List.of(r02, r09), idsSinRecordatorio(NOV_02, NOV_16));
    }

    @Test
    void notificacionesDelUsuarioSalenDeLaMasRecienteALaMasAnteriorYSinLasAjenas() {
        // fila como las anteriores a V7 (solo id_paciente) y otra con id_usuario
        jdbc.update("insert into notificacion (mensaje, id_paciente, id_reserva, fecha_envio) values ('Vieja', ?, ?, now() - interval '1 day')", pacienteA, r02);
        jdbc.update("insert into notificacion (mensaje, id_usuario, id_paciente, id_reserva, fecha_envio) values ('Nueva', ?, ?, ?, now())", pacienteA, pacienteA, r04);
        jdbc.update("insert into notificacion (mensaje, id_paciente, id_reserva) values ('Ajena', ?, ?)", pacienteB, reservaDeB);

        assertEquals(List.of("Nueva", "Vieja"), notificacionRepository
                .listarDelUsuario(pacienteA, PageRequest.of(0, 10))
                .map(Notificacion::getMensaje).getContent());
    }

    @Test
    void avisoDeCuentaSinOrigenYMarcaDeLeidasPorUsuario() {
        // aviso de cuenta (V7): sin reserva ni consulta y sin paciente
        long medico = jdbc.queryForObject("select id from medico limit 1", Long.class);
        jdbc.update("insert into notificacion (mensaje, titulo, id_usuario) values ('Aviso', 'Recuperación de contraseña', ?)", medico);
        jdbc.update("insert into notificacion (mensaje, id_paciente, id_reserva) values ('Recordatorio', ?, ?)", pacienteA, r02);

        assertEquals(1, notificacionRepository.contarNoLeidas(medico));
        assertEquals(1, notificacionRepository.contarNoLeidas(pacienteA));

        assertEquals(1, notificacionRepository.marcarLeidas(medico));
        assertEquals(0, notificacionRepository.contarNoLeidas(medico));
        assertEquals(1, notificacionRepository.contarNoLeidas(pacienteA)); // la del otro no cambia

        // toda notificación tiene destinatario
        assertThrows(DataIntegrityViolationException.class,
                () -> jdbc.update("insert into notificacion (mensaje) values ('Sin destinatario')"));
    }

    @Test
    void borrarDeLaBandejaOcultaSinPerderElRecordatorioYSoloLasPropias() {
        jdbc.update("insert into notificacion (mensaje, id_paciente, id_reserva) values ('Recordatorio', ?, ?)", pacienteA, r04);
        jdbc.update("insert into notificacion (mensaje, id_paciente, id_reserva) values ('Otro', ?, ?)", pacienteA, r02);
        jdbc.update("insert into notificacion (mensaje, id_paciente, id_reserva) values ('Ajena', ?, ?)", pacienteB, reservaDeB);
        long recordatorio = jdbc.queryForObject(
                "select id from notificacion where id_reserva = ?", Long.class, r04);
        long ajena = jdbc.queryForObject(
                "select id from notificacion where id_reserva = ?", Long.class, reservaDeB);

        // una ajena no se puede borrar
        assertEquals(0, notificacionRepository.ocultar(ajena, pacienteA));

        assertEquals(1, notificacionRepository.ocultar(recordatorio, pacienteA));
        assertEquals(List.of("Otro"), notificacionRepository.listarDelUsuario(pacienteA, PageRequest.of(0, 10))
                .map(Notificacion::getMensaje).getContent());
        assertEquals(1, notificacionRepository.contarNoLeidas(pacienteA));
        // ya borrada: no cuenta de nuevo
        assertEquals(0, notificacionRepository.ocultar(recordatorio, pacienteA));
        // el recordatorio sigue registrado: la tarea no lo vuelve a enviar
        assertTrue(notificacionRepository.existsByReservaId(r04));

        assertEquals(1, notificacionRepository.ocultarTodas(pacienteA));
        assertEquals(0, notificacionRepository.listarDelUsuario(pacienteA, PageRequest.of(0, 10)).getTotalElements());
        assertEquals(1, notificacionRepository.listarDelUsuario(pacienteB, PageRequest.of(0, 10)).getTotalElements());
    }

    // ------------------------------------------------- número de orden (V4)

    @Test
    void elNumeroDeUnaReservaCanceladaQuedaLibreYDosActivasNoPuedenCompartirlo() {
        // r16 es una reserva CANCELADA con el número 1 en el turno y la fecha
        long turno = jdbc.queryForObject("select id_turno from reserva_orden where id = ?", Long.class, r16);

        assertEquals(List.of(), reservaRepository.numerosEnUso(turno, NOV_16)); // la cancelada no lo ocupa

        reserva(pacienteA, turno, NOV_16, 1, "RESERVADO");                       // el 1 se puede volver a entregar
        reserva(pacienteB, turno, NOV_16, 2, "RESERVADO");
        assertEquals(List.of(1, 2), reservaRepository.numerosEnUso(turno, NOV_16));

        // una activa más con el mismo número sí lo rechaza la base
        assertThrows(DataIntegrityViolationException.class,
                () -> reserva(pacienteB, turno, NOV_16, 1, "RESERVADO"));
    }

    // ------------------------------------------------- zona horaria (hora del turno)

    /**
     * Las horas son hora de pared (columnas {@code time}): lo que se lee y se escribe debe
     * ser lo mismo en la base y en Java, sea cual sea la zona horaria de la JVM. Se corre
     * la suite con distintas zonas (-Duser.timezone) para verificarlo.
     */
    @Test
    void laHoraSeLeeTalCualEstaEnLaBaseSinCorrimientoDeZona() {
        // La semilla guarda el turno del lunes a las 09:00.
        ReservaOrden reserva = reservaRepository.buscarDetalleDelPaciente(r02, pacienteA).orElseThrow();

        assertEquals(LocalTime.of(9, 0), reserva.getTurno().getHoraInicio());
        assertEquals(LocalTime.of(9, 0), reserva.getHora());
    }

    @Test
    void laHoraSeEscribeTalCualEnLaBaseSinCorrimientoDeZona() {
        ReservaOrden base = reservaRepository.buscarDetalleDelPaciente(r02, pacienteA).orElseThrow();
        ReservaOrden nueva = new ReservaOrden();
        nueva.setPaciente(base.getPaciente());
        nueva.setTurno(base.getTurno());
        nueva.setFecha(LocalDate.of(2026, 11, 23));
        nueva.setHora(LocalTime.of(9, 30));
        nueva.setNumero(7);

        Long id = reservaRepository.saveAndFlush(nueva).getId();

        assertEquals("09:30:00", jdbc.queryForObject(
                "select hora::text from reserva_orden where id = ?", String.class, id));
    }

    // ------------------------------------------------- cédula y correo (unicidad)

    @Test
    void laMismaCedulaPuedeRepetirseEntreTiposDeUsuarioYLasConsultasDistinguenElTipo() {
        // la semilla trae al médico con la cédula 10000002; la misma persona también es paciente
        long comoPaciente = nuevoPaciente("10000002", "medico-paciente");

        assertTrue(usuarioRepository.existsByCiAndTipo("10000002", Perfil.MEDICO));
        assertTrue(usuarioRepository.existsByCiAndTipo("10000002", Perfil.PACIENTE));
        assertFalse(usuarioRepository.existsByCiAndTipo("10000002", Perfil.FUNCIONARIO));
        assertFalse(usuarioRepository.existsByCiAndTipo("10000001", Perfil.PACIENTE));

        // las dos personas conviven con la misma cédula y cada búsqueda por tipo trae a la suya
        assertEquals(2, jdbc.queryForObject("select count(*) from usuario where ci = '10000002'", Integer.class));
        assertEquals(comoPaciente, usuarioRepository.buscarPacientePorCi("10000002").orElseThrow().getId());
        assertEquals(comoPaciente,
                usuarioRepository.bloquearPacientePorCiParaRegistro("10000002").orElseThrow().getId());
    }

    @Test
    void laBaseRechazaDosUsuariosConLaMismaCedulaYElMismoTipo() {
        nuevoPaciente("39900077", "primero");

        assertThrows(DataIntegrityViolationException.class, () -> nuevoPaciente("39900077", "segundo"));
    }

    @Test
    void laUnicidadDeCorreoCuentaATodosLosUsuariosYNoDistingueMayusculas() {
        jdbc.update("""
                insert into usuario (ci, nombre, apellido, email, tipo, activo)
                values ('39900088', 'Pendiente', 'Activacion', 'Pendiente@Test.Local', 'FUNCIONARIO', false)
                """);

        // un interno pendiente de activación (inactivo) también bloquea el correo, como la base
        assertTrue(usuarioRepository.existsByEmail("pendiente@test.local"));
        assertTrue(usuarioRepository.existsByEmail("PENDIENTE@TEST.LOCAL"));
        assertFalse(usuarioRepository.existsByEmail("otro@test.local"));
        assertTrue(usuarioRepository.existsByEmailEnOtroUsuario("pendiente@test.local", -1L));
    }

    @Test
    void lasEnfermedadesYAlergiasNoSeRepitenSinDistinguirMayusculasYSeBorranConElPaciente() {
        // paciente sin reservas: se puede borrar físicamente
        long paciente = nuevoPaciente("39900099", "antecedentes");
        AntecedentePaciente asma = new AntecedentePaciente();
        asma.setPaciente(usuarioRepository.buscarPacientePorCi("39900099").orElseThrow());
        asma.setTipo(TipoAntecedente.ENFERMEDAD);
        asma.setNombre("Asma");
        antecedenteRepository.saveAndFlush(asma);
        // el mismo nombre como alergia sí puede estar
        jdbc.update("insert into antecedente_paciente (id_paciente, tipo, nombre) values (?, 'ALERGIA', 'asma')",
                paciente);

        assertEquals(2, antecedenteRepository.findByPacienteId(paciente).size());
        assertTrue(antecedenteRepository.findByPacienteId(pacienteB).isEmpty());
        assertEquals(1, jdbc.queryForObject(
                "select count(*) from auditoria where tabla = 'antecedente_paciente' and operacion = 'INSERT'"
                        + " and fila_id ->> 'id' = ?", Integer.class, asma.getId().toString()));

        jdbc.update("delete from usuario where id = ?", paciente);
        assertEquals(0, jdbc.queryForObject(
                "select count(*) from antecedente_paciente where id_paciente = ?", Integer.class, paciente));

        // al final: tras el error, la transacción del test queda abortada
        jdbc.update("insert into antecedente_paciente (id_paciente, tipo, nombre) values (?, 'ENFERMEDAD', 'Asma')",
                pacienteA);
        assertThrows(DataIntegrityViolationException.class, () -> jdbc.update(
                "insert into antecedente_paciente (id_paciente, tipo, nombre) values (?, 'ENFERMEDAD', 'ASMA')",
                pacienteA));
    }

    // ---------------------------------------------------------------- auxiliares

    private List<Long> idsReservas(Long especialidadId, LocalDate desde, LocalDate hasta, Sort.Direction direccion) {
        return ids(reservaRepository.buscarReservasDelPaciente(
                pacienteA, especialidadId, desde, hasta,
                PageRequest.of(0, 50, orden(direccion, "fecha", "hora", "id"))));
    }

    private List<Long> idsConsultas(Long especialidadId, LocalDate desde, LocalDate hasta, Sort.Direction direccion) {
        return consultaRepository.buscarHistoriaDelPaciente(
                        pacienteA, especialidadId, desde, hasta,
                        PageRequest.of(0, 50, orden(direccion, "reserva.fecha", "reserva.hora", "id")))
                .map(Consulta::getId).getContent();
    }

    private List<Long> turnosDelMedico(long medico, Integer minimo, Integer maximo, LocalDate fecha) {
        return turnoRepository.buscarPorMedico(medico, minimo, maximo, fecha, EstadoReserva.CANCELADO,
                        PageRequest.of(0, 50, Sort.by("id")))
                .map(TurnoSemanal::getId).getContent();
    }

    private List<Long> idsSinRecordatorio(LocalDate desde, LocalDate hasta) {
        return reservaRepository.buscarSinRecordatorio(desde, hasta).stream().map(ReservaOrden::getId).toList();
    }

    private static List<Long> ids(Page<ReservaOrden> pagina) {
        return pagina.map(ReservaOrden::getId).getContent();
    }

    private static Sort orden(Sort.Direction direccion, String... propiedades) {
        return Sort.by(direccion, propiedades);
    }

    private long nuevoPaciente(String ci, String etiqueta) {
        Long id = jdbc.queryForObject(
                "insert into usuario (ci, nombre, apellido, email, tipo) values (?, 'Paciente', ?, ?, 'PACIENTE') returning id",
                Long.class, ci, etiqueta, "listados." + etiqueta + "@test.local");
        jdbc.update("insert into paciente (id, registrado) values (?, true)", id);
        return id;
    }

    private long turno(String dia) {
        return jdbc.queryForObject("select id from turno_semanal where dia = ?", Long.class, dia);
    }

    private long reserva(long paciente, long turno, LocalDate fecha, int numero, String estado) {
        return jdbc.queryForObject("""
                insert into reserva_orden (fecha, hora, numero, estado, id_paciente, id_turno)
                select ?, t.hora_inicio, ?, ?, ?, t.id from turno_semanal t where t.id = ?
                returning id
                """, Long.class, fecha, numero, estado, paciente, turno);
    }

    private long consulta(long reserva, String diagnostico) {
        return jdbc.queryForObject(
                "insert into consulta (motivo, diagnostico, id_reserva) values ('Motivo', ?, ?) returning id",
                Long.class, diagnostico, reserva);
    }
}
