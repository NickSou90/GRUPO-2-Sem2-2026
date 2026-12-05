package com.grupo2_sem2_2026.medisync.repository;

import com.grupo2_sem2_2026.medisync.model.DiaSemana;
import com.grupo2_sem2_2026.medisync.model.EstadoReserva;
import com.grupo2_sem2_2026.medisync.model.EstadoTurno;
import com.grupo2_sem2_2026.medisync.model.Consultorio;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.Funcionario;
import com.grupo2_sem2_2026.medisync.model.Medico;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.model.TipoSuspension;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import com.grupo2_sem2_2026.medisync.dto.AltaTurnoRequest;
import com.grupo2_sem2_2026.medisync.dto.PreviewSuspensionDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.dto.SuspenderTurnoRequest;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.SolapamientoTurnoException;
import com.grupo2_sem2_2026.medisync.exception.TurnoInexistenteException;
import com.grupo2_sem2_2026.medisync.integration.PdfGenerator;
import com.grupo2_sem2_2026.medisync.integration.SupabaseStorageIntegration;
import com.grupo2_sem2_2026.medisync.service.CatalogoService;
import com.grupo2_sem2_2026.medisync.service.NotificacionService;
import com.grupo2_sem2_2026.medisync.service.ReservaService;
import com.grupo2_sem2_2026.medisync.service.TurnoService;
import com.grupo2_sem2_2026.medisync.dto.ReservaRequest;
import com.grupo2_sem2_2026.medisync.repository.ReservaRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import jakarta.persistence.EntityManager;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.test.annotation.DirtiesContext;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.boot.jdbc.test.autoconfigure.AutoConfigureTestDatabase;
import org.springframework.context.annotation.Import;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.test.context.bean.override.mockito.MockitoBean;

import java.time.DayOfWeek;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.ZoneId;
import java.util.HashSet;
import java.util.List;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.Mockito.when;

@DataJpaTest(properties = "spring.jpa.hibernate.ddl-auto=validate")
@AutoConfigureTestDatabase(replace = AutoConfigureTestDatabase.Replace.NONE)
@EnabledIfEnvironmentVariable(named = "MEDISYNC_DB_INTEGRATION", matches = "true")
@DirtiesContext(classMode = DirtiesContext.ClassMode.AFTER_CLASS) // libera el pool: Supabase limita las conexiones
@Import({TurnoService.class, ReservaService.class})
class TurnoRepositoryIntegrationTest {

    private static final LocalDate FECHA_RESERVA =
            LocalDate.now(ZoneId.of("America/Montevideo")).plusWeeks(2);

    @Autowired
    private TurnoRepository turnoRepository;

    @Autowired
    private UsuarioRepository usuarioRepository;

    @Autowired
    private ConsultorioRepository consultorioRepository;

    @Autowired
    private EspecialidadRepository especialidadRepository;

    @Autowired
    private ReservaRepository reservaRepository;

    @Autowired
    private TurnoService turnoService;

    @Autowired
    private ReservaService reservaService;

    @MockitoBean
    private CatalogoService catalogoService;

    @MockitoBean
    private NotificacionService notificacionService;

    @MockitoBean
    private PdfGenerator pdfGenerator;

    @MockitoBean
    private SupabaseStorageIntegration supabaseStorageIntegration;

    @Autowired
    private EntityManager entityManager;

    @BeforeEach
    void fijarActorDeAuditoria() {
        // La auditoría (V5) rechaza escrituras sin actor, y este slice no carga el aspecto que
        // lo fija en los services: los datos y las llamadas del test son del sistema. Es local a
        // la transacción del test, que se revierte al final.
        entityManager.createNativeQuery("select set_config('app.actor_sistema', 'FIXTURE_TEST', true)")
                .getSingleResult();
    }

    @Test
    void queriesDeTurnosSeValidanYEjecutanContraPostgresSinModificarDatos() {
        var pagina = PageRequest.of(0, 1, Sort.by("id"));

        assertTrue(turnoRepository.buscarPorConsultorio(-1L, pagina).isEmpty());
        assertTrue(turnoRepository.buscarSolapadosPorConsultorio(
                -1L, DiaSemana.LUNES, LocalTime.MIN, LocalTime.MAX
        ).isEmpty());
        assertTrue(turnoRepository.buscarSolapadosPorMedico(
                -1L, DiaSemana.LUNES, LocalTime.MIN, LocalTime.MAX
        ).isEmpty());
        assertTrue(turnoRepository.buscarSolapadosPorConsultorioExcluyendoTurno(
                -1L, DiaSemana.LUNES, LocalTime.MIN, LocalTime.MAX, -1L
        ).isEmpty());
        assertTrue(turnoRepository.buscarSolapadosPorMedicoExcluyendoTurno(
                -1L, DiaSemana.LUNES, LocalTime.MIN, LocalTime.MAX, -1L
        ).isEmpty());
        assertTrue(turnoRepository.buscarPorMedico(
                -1L, null, null, null, EstadoReserva.CANCELADO, pagina
        ).isEmpty());
    }

    // Los filtros opcionales en null rompían en PostgreSQL con «lower(bytea)»
    // (spring-data-jpa #3928): se ejecutan vacíos y llenos contra la base real.
    @Test
    void busquedasConFiltrosOpcionalesSeEjecutanContraPostgresSinModificarDatos() {
        var pagina = PageRequest.of(0, 1, Sort.by("id"));
        var fechaSinReservas = LocalDate.of(2000, 1, 1);

        assertTrue(turnoRepository.buscarPorMedico(
                -1L, 1, 5, LocalDate.of(2000, 1, 1), EstadoReserva.CANCELADO, pagina
        ).isEmpty());
        assertTrue(reservaRepository.buscarPendientesDeEmision(
                fechaSinReservas, null, null, null, null, pagina
        ).isEmpty());
        assertTrue(reservaRepository.buscarPendientesDeEmision(
                fechaSinReservas, 1L, "Ana Pérez", "1234", "Gómez", pagina
        ).isEmpty());
    }

    @Test
    void reservasActivasDelTurnoIncluyenEmitidasYExcluyenCanceladasYOtrasFechas() {
        DatosPrueba datos = crearDatosPrueba();
        TurnoSemanal turno = guardarTurno(datos, datos.medico(), datos.consultorio());
        ReservaOrden emitida = reserva(datos, turno, FECHA_RESERVA);
        emitida.setEstado(EstadoReserva.EMITIDO);
        emitida.setFuncionario(datos.funcionario());
        reservaRepository.saveAndFlush(emitida);
        ReservaOrden cancelada = reserva(datos, turno, FECHA_RESERVA);
        cancelada.setEstado(EstadoReserva.CANCELADO);
        reservaRepository.saveAndFlush(cancelada);
        reservaRepository.saveAndFlush(reserva(datos, turno, FECHA_RESERVA.plusWeeks(1)));

        assertEquals(List.of(emitida.getId()), reservaRepository
                .buscarActivasPorTurnoYFecha(turno.getId(), FECHA_RESERVA).stream()
                .map(ReservaOrden::getId).toList());
        assertEquals(1L, reservaRepository.contarReservasActivas(turno.getId(), FECHA_RESERVA));
    }

    @Test
    void altaContraPostgresPersisteYDetectaConflictoDeConsultorioYMedico() {
        DatosPrueba datos = crearDatosPrueba();
        SesionDTO sesion = sesion(datos.funcionario().getId(), Perfil.FUNCIONARIO);

        var creado = turnoService.darAltaTurno(sesion, request(datos.medico(), datos.consultorio()));
        assertEquals(EstadoTurno.HABILITADO, creado.estado());
        assertTrue(turnoRepository.existsById(creado.id()));

        assertThrows(SolapamientoTurnoException.class, () -> turnoService.darAltaTurno(
                sesion, request(datos.otroMedico(), datos.consultorio())
        ));
        assertThrows(SolapamientoTurnoException.class, () -> turnoService.darAltaTurno(
                sesion, request(datos.medico(), datos.otroConsultorio())
        ));
    }

    @Test
    void confirmacionDetectaReservasCambiadasDesdePreviewYNoSuspende() {
        DatosPrueba datos = crearDatosPrueba();
        TurnoSemanal turno = guardarTurno(datos, datos.medico(), datos.consultorio());
        SesionDTO sesion = sesion(datos.funcionario().getId(), Perfil.FUNCIONARIO);

        PreviewSuspensionDTO preview = turnoService.previsualizarSuspension(
                sesion, turno.getId(), TipoSuspension.TEMPORAL
        );
        reservaRepository.saveAndFlush(reserva(datos, turno, FECHA_RESERVA));

        DatosInvalidosException exception = assertThrows(DatosInvalidosException.class,
                () -> turnoService.suspenderTurno(sesion, new SuspenderTurnoRequest(
                        turno.getId(), TipoSuspension.TEMPORAL, preview.fechaEntradaEnVigor(),
                        preview.huellaReservasConfirmadas()
                )));

        assertTrue(exception.getMessage().contains("Vuelve a previsualizar"));
        assertEquals(EstadoTurno.HABILITADO, turnoRepository.findById(turno.getId())
                .orElseThrow().getEstadoTurno());
    }

    @Test
    void turnoSuspendidoPermiteReservasAnterioresYRechazaDesdeFechaVigente() {
        DatosPrueba datos = crearDatosPrueba();
        TurnoSemanal turno = guardarTurno(datos, datos.medico(), datos.consultorio());
        LocalDate fechaVigencia = FECHA_RESERVA.plusWeeks(1);
        turno.setEstadoTurno(EstadoTurno.SUSPENDIDO_TEMPORAL);
        turno.setFechaSuspension(fechaVigencia);
        turnoRepository.saveAndFlush(turno);
        SesionDTO sesion = sesion(datos.paciente().getId(), Perfil.PACIENTE);

        var reserva = reservaService.reservarOrden(
                sesion, new ReservaRequest(turno.getId(), FECHA_RESERVA, LocalTime.of(9, 0))
        );
        assertEquals(EstadoReserva.RESERVADO, reserva.estado());
        assertThrows(TurnoInexistenteException.class, () -> reservaService.reservarOrden(
                sesion, new ReservaRequest(turno.getId(), fechaVigencia, LocalTime.of(9, 0))
        ));
    }

    private DatosPrueba crearDatosPrueba() {
        String sufijo = UUID.randomUUID().toString().replace("-", "");
        Funcionario funcionario = guardarUsuario(new Funcionario(), "funcionario" + sufijo);
        Paciente paciente = new Paciente();
        paciente.setRegistrado(true);
        paciente = guardarUsuario(paciente, "paciente" + sufijo);

        Especialidad especialidad = new Especialidad();
        especialidad.setNombre("Integracion " + sufijo);
        especialidad.setRequierePase(false);
        especialidad = especialidadRepository.saveAndFlush(especialidad);

        Medico medico = new Medico();
        medico.setEspecialidades(new HashSet<>(List.of(especialidad)));
        medico = guardarUsuario(medico, "medico-a" + sufijo);
        Medico otroMedico = new Medico();
        otroMedico.setEspecialidades(new HashSet<>(List.of(especialidad)));
        otroMedico = guardarUsuario(otroMedico, "medico-b" + sufijo);

        int numeroBase = Integer.parseInt(sufijo.substring(0, 6), 16) + 1000;
        Consultorio consultorio = guardarConsultorio(numeroBase, 17);
        Consultorio otroConsultorio = guardarConsultorio(numeroBase + 1, 17);
        return new DatosPrueba(funcionario, paciente, medico, otroMedico, especialidad,
                consultorio, otroConsultorio);
    }

    private <T extends com.grupo2_sem2_2026.medisync.model.Usuario> T guardarUsuario(T usuario, String identificador) {
        usuario.setDni(Math.floorMod(identificador.hashCode(), 2_000_000_000));
        usuario.setNombre("Prueba");
        usuario.setApellido("Integracion");
        usuario.setCorreo("delivered+" + identificador + "@resend.dev");
        usuario.setActivo(true);
        usuarioRepository.saveAndFlush(usuario);
        return usuario;
    }

    private Consultorio guardarConsultorio(int numero, int piso) {
        Consultorio consultorio = new Consultorio();
        consultorio.setNumero(numero);
        consultorio.setPiso(piso);
        return consultorioRepository.saveAndFlush(consultorio);
    }

    private TurnoSemanal guardarTurno(DatosPrueba datos, Medico medico, Consultorio consultorio) {
        TurnoSemanal turno = new TurnoSemanal();
        turno.setDia(diaSemana(FECHA_RESERVA));
        turno.setHoraInicio(LocalTime.of(9, 0));
        turno.setHoraFin(LocalTime.NOON);
        turno.setCantidadCupos(12);
        turno.setEstadoTurno(EstadoTurno.HABILITADO);
        turno.setMedico(medico);
        turno.setEspecialidad(datos.especialidad());
        turno.setConsultorio(consultorio);
        turno.setFuncionario(datos.funcionario());
        return turnoRepository.saveAndFlush(turno);
    }

    private ReservaOrden reserva(DatosPrueba datos, TurnoSemanal turno, LocalDate fecha) {
        ReservaOrden reserva = new ReservaOrden();
        reserva.setFecha(fecha);
        reserva.setHora(turno.getHoraInicio());
        reserva.setNumero(1);
        reserva.setEstado(EstadoReserva.RESERVADO);
        reserva.setPaciente(datos.paciente());
        reserva.setTurno(turno);
        return reserva;
    }

    private AltaTurnoRequest request(Medico medico, Consultorio consultorio) {
        return new AltaTurnoRequest(diaSemana(FECHA_RESERVA), LocalTime.of(9, 0), LocalTime.NOON,
                medico.getId(), medico.getEspecialidades().iterator().next().getId(),
                consultorio.getId());
    }

    private SesionDTO sesion(Long usuarioId, Perfil perfil) {
        return new SesionDTO(null, null, usuarioId.toString(), null, null, perfil);
    }

    private DiaSemana diaSemana(LocalDate fecha) {
        return switch (fecha.getDayOfWeek()) {
            case MONDAY -> DiaSemana.LUNES;
            case TUESDAY -> DiaSemana.MARTES;
            case WEDNESDAY -> DiaSemana.MIERCOLES;
            case THURSDAY -> DiaSemana.JUEVES;
            case FRIDAY -> DiaSemana.VIERNES;
            case SATURDAY -> DiaSemana.SABADO;
            case SUNDAY -> DiaSemana.DOMINGO;
        };
    }

    private record DatosPrueba(
            Funcionario funcionario,
            Paciente paciente,
            Medico medico,
            Medico otroMedico,
            Especialidad especialidad,
            Consultorio consultorio,
            Consultorio otroConsultorio
    ) {
    }
}
