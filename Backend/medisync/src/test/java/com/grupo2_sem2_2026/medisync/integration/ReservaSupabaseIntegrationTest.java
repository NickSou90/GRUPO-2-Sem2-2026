package com.grupo2_sem2_2026.medisync.integration;

import com.grupo2_sem2_2026.medisync.dto.ReservaDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservaRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.CapacidadTurnoAgotadaException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.PaseRequeridoException;
import com.grupo2_sem2_2026.medisync.exception.ReservaNoPermitidaException;
import com.grupo2_sem2_2026.medisync.exception.TurnoInexistenteException;
import com.grupo2_sem2_2026.medisync.model.EstadoReserva;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.repository.ReservaRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import com.grupo2_sem2_2026.medisync.service.ReservaService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.test.annotation.DirtiesContext;
import org.junit.jupiter.api.condition.EnabledIfSystemProperty;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

import java.time.LocalDate;
import java.time.LocalTime;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertInstanceOf;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.Mockito.when;

// sin clave de Resend: aunque el .env la tenga, los tests nunca mandan correos reales
@SpringBootTest(properties = "RESEND_API_KEY=")
@EnabledIfSystemProperty(named = "medisync.integration", matches = "true")
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS) // libera el pool: Supabase limita las conexiones
class ReservaSupabaseIntegrationTest {

    private static final String TOKEN_PRUEBA = "token-reserva-integracion";

    /** Sesión con la que el test llama al service (la que autenticaría la cadena de seguridad). */
    private SesionDTO sesionActual;

    @Autowired
    private ReservaService reservaService;

    @Autowired
    private UsuarioRepository usuarioRepository;

    @Autowired
    private ReservaRepository reservaRepository;

    @Autowired
    private JdbcTemplate jdbcTemplate;

    private TransactionTemplate transactionTemplate;

    // Fixture: salvo que se pasen -Dmedisync.integration.paciente-id / turno-id / fecha, se toman
    // de los datos QA 'qa.*' de la base de pruebas (paciente qa.pac01 y el turno de los
    // lunes de Clínica Médica del médico qa.med1, sin pase previo).
    @Value("${medisync.integration.paciente-id:#{null}}")
    private Long pacienteIdConfigurado;

    @Value("${medisync.integration.turno-id:#{null}}")
    private Long turnoIdConfigurado;

    @Value("${medisync.integration.fecha:#{null}}")
    private LocalDate fechaConfigurada;

    private Long pacienteId;
    private Long turnoId;
    private LocalDate fecha;

    @BeforeEach
    void resolverFixture() {
        pacienteId = pacienteIdConfigurado != null ? pacienteIdConfigurado : jdbcTemplate.queryForObject(
                "select id from public.usuario where email = 'delivered+qa.pac01@resend.dev'", Long.class);
        turnoId = turnoIdConfigurado != null ? turnoIdConfigurado : jdbcTemplate.queryForObject("""
                select t.id from public.turno_semanal t
                join public.usuario m on m.id = t.id_medico
                join public.especialidad e on e.id = t.id_especialidad
                where m.email = 'qa.med1@medisync.uy' and e.nombre = 'QA Clínica Médica'
                  and t.dia = 'LUNES' and t.estado = 'HABILITADO'
                """, Long.class);
        if (fechaConfigurada != null) {
            fecha = fechaConfigurada;
        } else {
            // un lunes futuro que no sea el primero del mes (esas fechas ya tienen reservas del seed)
            LocalDate candidata = LocalDate.now(java.time.ZoneId.of("America/Montevideo")).plusDays(14);
            while (candidata.getDayOfWeek() != java.time.DayOfWeek.MONDAY || candidata.getDayOfMonth() <= 7) {
                candidata = candidata.plusDays(1);
            }
            fecha = candidata;
        }
    }

    @Autowired
    void configureTransactionTemplate(PlatformTransactionManager transactionManager) {
        transactionTemplate = new TransactionTemplate(transactionManager);
    }

    @Test
    void reservaTurnoEnPostgresYDejaLaReservaPersistida() {
        // Se verifica dentro de una transacción que se revierte: con id IDENTITY el
        // INSERT llega igual a PostgreSQL (valida FKs y restricciones reales), pero la
        // reserva no queda y no condiciona al resto de los tests ni a corridas futuras
        // (el mismo paciente no puede reservar dos veces el mismo turno y fecha).
        transactionTemplate.executeWithoutResult(status -> {
            verificarReservaPersistida();
            status.setRollbackOnly();
        });
    }

    private void verificarReservaPersistida() {
        long reservasAntes = contarReservasDelTurno();
        SesionDTO sesion = new SesionDTO(TOKEN_PRUEBA, null, pacienteId.toString(), null, null, Perfil.PACIENTE);

        ReservaDTO response = AutenticacionDePrueba.como(sesion, () -> reservaService.reservarOrden(
                sesion,
                new ReservaRequest(turnoId, fecha, horaDelTurno())
        ));

        Paciente paciente = assertInstanceOf(
                Paciente.class,
                usuarioRepository.findById(pacienteId).orElseThrow()
        );
        ReservaOrden reservada = reservaRepository.findById(response.id()).orElseThrow();

        assertTrue(paciente.isActivo());
        assertTrue(paciente.isRegistrado());
        assertEquals(pacienteId, response.pacienteId());
        assertEquals(turnoId, response.turnoId());
        assertEquals(fecha, response.fecha());
        assertTrue(response.numeroEnTurno() > 0);
        assertEquals(EstadoReserva.RESERVADO, response.estado());
        assertEquals(pacienteId, reservada.getPaciente().getId());
        assertEquals(turnoId, reservada.getTurno().getId());
        assertEquals(EstadoReserva.RESERVADO, reservada.getEstado());
        assertNull(reservada.getPase());
        assertEquals(reservasAntes + 1, contarReservasDelTurno());
    }

    @Test
    void rechazaDiaQueNoCoincideSinEscribirUnaReserva() {
        long reservasAntes = contarReservasDelTurno();
        autenticarPacienteDePrueba();

        assertThrows(TurnoInexistenteException.class, () -> reservaService.reservarOrden(
                sesionActual,
                new ReservaRequest(turnoId, fecha.plusDays(1), horaDelTurno())
        ));

        assertEquals(reservasAntes, contarReservasDelTurno());
    }

    @Test
    void rechazaTurnoInexistenteSinEscribirUnaReserva() {
        autenticarPacienteDePrueba();

        assertRechazoSinReserva(
                TurnoInexistenteException.class,
                new ReservaRequest(-1L, fecha, LocalTime.NOON),
                () -> {}
        );
    }

    @Test
    void rechazaFechaPasadaSinEscribirUnaReserva() {
        autenticarPacienteDePrueba();

        assertRechazoSinReserva(
                TurnoInexistenteException.class,
                new ReservaRequest(turnoId, LocalDate.now(java.time.ZoneId.of("America/Montevideo")).minusDays(7), horaDelTurno()),
                () -> {}
        );
    }

    @Test
    void rechazaTurnoSuspendidoSinEscribirUnaReserva() {
        autenticarPacienteDePrueba();

        assertRechazoSinReserva(
                TurnoInexistenteException.class,
                new ReservaRequest(turnoId, fecha, horaDelTurno()),
                () -> jdbcTemplate.update(
                        "update public.turno_semanal set estado = 'SUSPENDIDO_TEMPORAL' where id = ?",
                        turnoId
                )
        );
    }

    @Test
    void rechazaFechaDesdeLaSuspensionSinEscribirUnaReserva() {
        autenticarPacienteDePrueba();

        assertRechazoSinReserva(
                TurnoInexistenteException.class,
                new ReservaRequest(turnoId, fecha, horaDelTurno()),
                () -> jdbcTemplate.update(
                        "update public.turno_semanal set fecha_suspension = ? where id = ?",
                        fecha,
                        turnoId
                )
        );
    }

    @Test
    void rechazaCuandoNoQuedanCuposSinEscribirUnaReserva() {
        autenticarPacienteDePrueba();

        assertRechazoSinReserva(
                CapacidadTurnoAgotadaException.class,
                new ReservaRequest(turnoId, fecha, horaDelTurno()),
                () -> {
                    // cantidad_cupos tiene CHECK > 0: si la fecha no tiene reservas se agrega
                    // una de otro paciente para poder dejar el turno lleno.
                    jdbcTemplate.update(
                            """
                            insert into public.reserva_orden (fecha, hora, numero, estado, id_paciente, id_turno)
                            select ?, t.hora_inicio, 1, 'RESERVADO',
                                   (select min(p.id) from public.paciente p where p.id <> ?), t.id
                            from public.turno_semanal t
                            where t.id = ?
                              and not exists (select 1 from public.reserva_orden r
                                              where r.id_turno = t.id and r.fecha = ?
                                                and r.estado = 'RESERVADO')
                            """,
                            fecha, pacienteId, turnoId, fecha
                    );
                    jdbcTemplate.update(
                            """
                            update public.turno_semanal
                            set cantidad_cupos = (
                                select count(*) from public.reserva_orden
                                where id_turno = ? and fecha = ? and estado = 'RESERVADO'
                            )
                            where id = ?
                            """,
                            turnoId,
                            fecha,
                            turnoId
                    );
                }
        );
    }

    @Test
    void rechazaEspecialidadQueRequierePaseSinPaseVigente() {
        autenticarPacienteDePrueba();

        assertRechazoSinReserva(
                PaseRequeridoException.class,
                new ReservaRequest(turnoId, fecha, horaDelTurno()),
                () -> jdbcTemplate.update(
                        """
                        update public.especialidad
                        set requiere_pase = true
                        where id = (
                            select id_especialidad from public.turno_semanal where id = ?
                        )
                        """,
                        turnoId
                )
        );
    }

    @Test
    void rechazaPacienteInactivoSinEscribirUnaReserva() {
        autenticarPacienteDePrueba();

        assertRechazoSinReserva(
                ReservaNoPermitidaException.class,
                new ReservaRequest(turnoId, fecha, horaDelTurno()),
                () -> jdbcTemplate.update(
                        "update public.usuario set activo = false where id = ?",
                        pacienteId
                )
        );
    }

    @Test
    void rechazaPacienteNoRegistradoSinEscribirUnaReserva() {
        autenticarPacienteDePrueba();

        assertRechazoSinReserva(
                ReservaNoPermitidaException.class,
                new ReservaRequest(turnoId, fecha, horaDelTurno()),
                () -> jdbcTemplate.update(
                        "update public.paciente set registrado = false where id = ?",
                        pacienteId
                )
        );
    }

    @Test
    void rechazaSesionDeOtroPerfilSinEscribirUnaReserva() {
        autenticarSesion(pacienteId.toString(), Perfil.MEDICO);

        assertRechazoSinReserva(
                ReservaNoPermitidaException.class,
                new ReservaRequest(turnoId, fecha, horaDelTurno()),
                () -> {}
        );
    }

    @Test
    void rechazaSesionSinUsuarioLocalSinEscribirUnaReserva() {
        autenticarSesion(Long.toString(Long.MAX_VALUE), Perfil.PACIENTE);

        assertRechazoSinReserva(
                ReservaNoPermitidaException.class,
                new ReservaRequest(turnoId, fecha, horaDelTurno()),
                () -> {}
        );
    }

    @Test
    void rechazaSesionQueApuntaAUnFuncionarioSinEscribirUnaReserva() {
        Long funcionarioId = jdbcTemplate.queryForObject(
                "select id_funcionario from public.turno_semanal where id = ?",
                Long.class,
                turnoId
        );
        autenticarSesion(funcionarioId.toString(), Perfil.PACIENTE);

        assertRechazoSinReserva(
                ReservaNoPermitidaException.class,
                new ReservaRequest(turnoId, fecha, horaDelTurno()),
                () -> {}
        );
    }

    @Test
    void rechazaSolicitudIncompletaSinEscribirUnaReserva() {
        autenticarPacienteDePrueba();

        assertRechazoSinReserva(DatosInvalidosException.class, null, () -> {});
        assertRechazoSinReserva(
                DatosInvalidosException.class,
                new ReservaRequest(null, fecha, LocalTime.NOON),
                () -> {}
        );
        assertRechazoSinReserva(
                DatosInvalidosException.class,
                new ReservaRequest(turnoId, null, LocalTime.NOON),
                () -> {}
        );
    }

    @Test
    void rechazaHoraFaltanteSinEscribirUnaReserva() {
        autenticarPacienteDePrueba();

        assertRechazoSinReserva(
                DatosInvalidosException.class,
                new ReservaRequest(turnoId, fecha, null),
                () -> {}
        );
    }

    /** Primera hora del turno de prueba, siempre dentro de su grilla. */
    private LocalTime horaDelTurno() {
        return jdbcTemplate.queryForObject(
                "select hora_inicio from public.turno_semanal where id = ?", LocalTime.class, turnoId
        );
    }

    private void autenticarPacienteDePrueba() {
        autenticarSesion(pacienteId.toString(), Perfil.PACIENTE);
    }

    private void autenticarSesion(String usuarioId, Perfil perfil) {
        sesionActual = new SesionDTO(TOKEN_PRUEBA, null, usuarioId, null, null, perfil);
    }

    private long contarReservasDelTurno() {
        Long count = jdbcTemplate.queryForObject(
                "select count(*) from public.reserva_orden where id_turno = ? and fecha = ?",
                Long.class,
                turnoId,
                fecha
        );
        return count == null ? 0 : count;
    }

    private void assertRechazoSinReserva(
            Class<? extends RuntimeException> exceptionType,
            ReservaRequest request,
            Runnable prepararFixture
    ) {
        transactionTemplate.executeWithoutResult(status -> {
            // la auditoría (V5) rechaza escrituras sin actor: la preparación es del sistema
            // (local a la transacción; el service fija después su propio actor)
            jdbcTemplate.queryForObject(
                    "select set_config('app.actor_sistema', 'FIXTURE_TEST', true)", String.class);
            prepararFixture.run();
            long reservasAntes = contarReservasDelTurno();

            assertThrows(
                    exceptionType,
                    () -> reservaService.reservarOrden(sesionActual, request)
            );

            assertEquals(reservasAntes, contarReservasDelTurno());
            status.setRollbackOnly();
        });
    }
}
