package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.ReservaDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservaRequest;
import com.grupo2_sem2_2026.medisync.dto.OrdenDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservaParaEmisionDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.CapacidadTurnoAgotadaException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.OrdenFechaInvalidaException;
import com.grupo2_sem2_2026.medisync.exception.OrdenInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.PaseRequeridoException;
import com.grupo2_sem2_2026.medisync.exception.PresentacionFueraDePlazoException;
import com.grupo2_sem2_2026.medisync.exception.ReservaNoPermitidaException;
import com.grupo2_sem2_2026.medisync.integration.PdfGenerator;
import com.grupo2_sem2_2026.medisync.exception.TurnoInexistenteException;
import com.grupo2_sem2_2026.medisync.model.DiaSemana;
import com.grupo2_sem2_2026.medisync.model.Consultorio;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.EstadoPase;
import com.grupo2_sem2_2026.medisync.model.EstadoReserva;
import com.grupo2_sem2_2026.medisync.model.EstadoTurno;
import com.grupo2_sem2_2026.medisync.model.Funcionario;
import com.grupo2_sem2_2026.medisync.model.Medico;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Pase;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import com.grupo2_sem2_2026.medisync.model.Usuario;
import com.grupo2_sem2_2026.medisync.repository.PaseRepository;
import com.grupo2_sem2_2026.medisync.repository.ReservaRepository;
import com.grupo2_sem2_2026.medisync.repository.EspecialidadRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;

import java.time.LocalDate;
import java.time.LocalTime;
import java.time.ZoneId;
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class ReservaServiceTest {

    private static final LocalDate FECHA_RESERVA =
            LocalDate.now(ZoneId.of("America/Montevideo")).plusWeeks(1);
    private static final LocalTime HORA = LocalTime.of(9, 30);

    @Mock
    private UsuarioRepository usuarioRepository;

    @Mock
    private ReservaRepository reservaRepository;

    @Mock
    private PaseRepository paseRepository;

    @Mock
    private EspecialidadRepository especialidadRepository;

    @Mock
    private NotificacionService notificacionService;

    @Mock
    private PdfGenerator pdfGenerator;

    @InjectMocks
    private ReservaService reservaService;

    @Test
    void reservaConCupoAsignaNumeroYEstado() {
        Paciente paciente = pacienteAutenticado();
        TurnoSemanal turno = turno(4, false);
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(paciente));
        when(reservaRepository.bloquearTurnoParaReserva(18L)).thenReturn(Optional.of(turno));
        when(especialidadRepository.bloquearPorId(3L)).thenReturn(Optional.of(turno.getEspecialidad()));
        when(reservaRepository.contarReservasActivas(18L, FECHA_RESERVA)).thenReturn(3L);
        when(reservaRepository.numerosEnUso(18L, FECHA_RESERVA)).thenReturn(List.of(1, 2, 3));
        when(reservaRepository.save(any(ReservaOrden.class))).thenAnswer(invocation -> {
            ReservaOrden reserva = invocation.getArgument(0);
            reserva.setId(73L);
            return reserva;
        });

        ReservaDTO response = reservaService.reservarOrden(
                sesionPaciente(), new ReservaRequest(18L, FECHA_RESERVA, HORA)
        );

        ArgumentCaptor<ReservaOrden> reservaCaptor = ArgumentCaptor.forClass(ReservaOrden.class);
        verify(reservaRepository).save(reservaCaptor.capture());
        ReservaOrden reservada = reservaCaptor.getValue();
        assertEquals(paciente, reservada.getPaciente());
        assertEquals(4, reservada.getNumero());
        assertEquals(HORA, reservada.getHora());
        assertEquals(EstadoReserva.RESERVADO, reservada.getEstado());
        verify(especialidadRepository).bloquearPorId(3L);
        assertEquals(73L, response.id());
        assertEquals(42L, response.pacienteId());
        assertEquals(9L, response.medicoId());
        assertEquals(3L, response.especialidadId());
        assertEquals(18L, response.turnoId());
        assertEquals(4, response.numeroEnTurno());
        assertEquals(EstadoReserva.RESERVADO, response.estado());
        verify(paseRepository, never()).save(any(Pase.class));
    }

    @Test
    void noGuardaReservaCuandoElCupoEstaAgotado() {
        TurnoSemanal turno = turno(3, false);
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(pacienteAutenticado()));
        when(reservaRepository.bloquearTurnoParaReserva(18L)).thenReturn(Optional.of(turno));
        when(especialidadRepository.bloquearPorId(3L)).thenReturn(Optional.of(turno.getEspecialidad()));
        when(reservaRepository.contarReservasActivas(18L, FECHA_RESERVA)).thenReturn(3L);

        assertThrows(CapacidadTurnoAgotadaException.class, () -> reservaService.reservarOrden(
                sesionPaciente(), new ReservaRequest(18L, FECHA_RESERVA, HORA)
        ));

        verify(reservaRepository, never()).save(any(ReservaOrden.class));
    }

    @Test
    void rechazaHoraFaltanteSinTocarElTurno() {
        assertThrows(DatosInvalidosException.class, () -> reservaService.reservarOrden(
                sesionPaciente(), new ReservaRequest(18L, FECHA_RESERVA, null)
        ));

        verify(reservaRepository, never()).bloquearTurnoParaReserva(18L);
    }

    @Test
    void rechazaHoraFueraDeLaGrillaDelTurno() {
        // 09:15 no cae en la grilla, 12:00 es la hora de fin (excluida) y 08:30 está antes
        for (LocalTime hora : List.of(LocalTime.of(9, 15), LocalTime.NOON, LocalTime.of(8, 30))) {
            TurnoSemanal turno = turno(6, false);
            prepararPacienteYTurno(turno);
            when(especialidadRepository.bloquearPorId(3L)).thenReturn(Optional.of(turno.getEspecialidad()));

            assertThrows(DatosInvalidosException.class, () -> reservaService.reservarOrden(
                    sesionPaciente(), new ReservaRequest(18L, FECHA_RESERVA, hora)
            ));
        }

        verify(reservaRepository, never()).save(any(ReservaOrden.class));
    }

    @Test
    void rechazaHoraOcupadaPorUnaReservaActiva() {
        TurnoSemanal turno = turno(6, false);
        prepararPacienteYTurno(turno);
        when(especialidadRepository.bloquearPorId(3L)).thenReturn(Optional.of(turno.getEspecialidad()));
        ReservaOrden ocupada = new ReservaOrden();
        ocupada.setHora(HORA);
        ocupada.setEstado(EstadoReserva.EMITIDO);
        when(reservaRepository.buscarActivasPorTurnoYFecha(18L, FECHA_RESERVA)).thenReturn(List.of(ocupada));

        CapacidadTurnoAgotadaException exception = assertThrows(CapacidadTurnoAgotadaException.class,
                () -> reservaService.reservarOrden(sesionPaciente(), new ReservaRequest(18L, FECHA_RESERVA, HORA)));

        assertEquals("La hora seleccionada ya no está disponible para esa fecha.", exception.getMessage());
        verify(reservaRepository, never()).save(any(ReservaOrden.class));
    }

    @Test
    void reservaLaHoraLibreAunqueOtraHoraDelTurnoEsteOcupada() {
        TurnoSemanal turno = turno(6, false);
        prepararPacienteYTurno(turno);
        when(especialidadRepository.bloquearPorId(3L)).thenReturn(Optional.of(turno.getEspecialidad()));
        ReservaOrden ocupada = new ReservaOrden();
        ocupada.setHora(LocalTime.of(9, 0));
        ocupada.setEstado(EstadoReserva.RESERVADO);
        when(reservaRepository.buscarActivasPorTurnoYFecha(18L, FECHA_RESERVA)).thenReturn(List.of(ocupada));
        when(reservaRepository.save(any(ReservaOrden.class))).thenAnswer(invocation -> invocation.getArgument(0));

        reservaService.reservarOrden(sesionPaciente(), new ReservaRequest(18L, FECHA_RESERVA, HORA));

        ArgumentCaptor<ReservaOrden> reservaCaptor = ArgumentCaptor.forClass(ReservaOrden.class);
        verify(reservaRepository).save(reservaCaptor.capture());
        assertEquals(HORA, reservaCaptor.getValue().getHora());
    }

    @Test
    void requierePaseVigenteAntesDePersistirReserva() {
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(pacienteAutenticado()));
        TurnoSemanal turno = turno(3, true);
        when(reservaRepository.bloquearTurnoParaReserva(18L)).thenReturn(Optional.of(turno));
        when(especialidadRepository.bloquearPorId(3L)).thenReturn(Optional.of(turno.getEspecialidad()));
        when(reservaRepository.contarReservasActivas(18L, FECHA_RESERVA)).thenReturn(0L);
        when(paseRepository.buscarPaseHabilitado(42L, 3L, FECHA_RESERVA)).thenReturn(Optional.empty());

        assertThrows(PaseRequeridoException.class, () -> reservaService.reservarOrden(
                sesionPaciente(), new ReservaRequest(18L, FECHA_RESERVA, HORA)
        ));

        verify(reservaRepository, never()).save(any(ReservaOrden.class));
        verify(paseRepository, never()).save(any(Pase.class));
    }

    @Test
    void reservaUsaElPacienteDeLaSesionYActualizaElPase() {
        Paciente paciente = pacienteAutenticado();
        Pase pase = new Pase();
        pase.setId(55L);
        pase.setEstado(EstadoPase.HABILITADO);
        TurnoSemanal turno = turno(3, true);
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(paciente));
        when(reservaRepository.bloquearTurnoParaReserva(18L)).thenReturn(Optional.of(turno));
        when(especialidadRepository.bloquearPorId(3L)).thenReturn(Optional.of(turno.getEspecialidad()));
        when(reservaRepository.contarReservasActivas(18L, FECHA_RESERVA)).thenReturn(0L);
        when(reservaRepository.numerosEnUso(18L, FECHA_RESERVA)).thenReturn(List.of());
        when(paseRepository.buscarPaseHabilitado(42L, 3L, FECHA_RESERVA))
                .thenReturn(Optional.of(pase));
        when(paseRepository.save(pase)).thenReturn(pase);
        when(reservaRepository.save(any(ReservaOrden.class))).thenAnswer(invocation -> {
            ReservaOrden reserva = invocation.getArgument(0);
            reserva.setId(73L);
            return reserva;
        });

        reservaService.reservarOrden(sesionPaciente(), new ReservaRequest(18L, FECHA_RESERVA, HORA));

        assertEquals(EstadoPase.EN_USO, pase.getEstado());
        verify(paseRepository).save(pase);
        ArgumentCaptor<ReservaOrden> reservaCaptor = ArgumentCaptor.forClass(ReservaOrden.class);
        verify(reservaRepository).save(reservaCaptor.capture());
        assertEquals(55L, reservaCaptor.getValue().getPase().getId());
    }

    @Test
    void rechazaSesionQueNoPerteneceAPaciente() {
        SesionDTO sesion = new SesionDTO("token", null, "42", null, null, Perfil.MEDICO);

        assertThrows(ReservaNoPermitidaException.class, () -> reservaService.reservarOrden(
                sesion, new ReservaRequest(18L, FECHA_RESERVA, HORA)
        ));

        verify(reservaRepository, never()).bloquearTurnoParaReserva(18L);
    }

    @Test
    void rechazaRequestNuloSinValidarSesion() {
        assertThrows(DatosInvalidosException.class, () -> reservaService.reservarOrden(sesionPaciente(), null));

        verifyNoInteractions(usuarioRepository, reservaRepository, paseRepository);
    }

    @Test
    void rechazaTurnoOFechaNulosAntesDeValidarSesion() {
        assertThrows(DatosInvalidosException.class, () -> reservaService.reservarOrden(
                sesionPaciente(), new ReservaRequest(null, FECHA_RESERVA, HORA)
        ));
        assertThrows(DatosInvalidosException.class, () -> reservaService.reservarOrden(
                sesionPaciente(), new ReservaRequest(18L, null, HORA)
        ));

        verifyNoInteractions(usuarioRepository, reservaRepository, paseRepository);
    }

    @Test
    void rechazaSesionNula() {

        assertThrows(ReservaNoPermitidaException.class, () -> reservaService.reservarOrden(
                null, new ReservaRequest(18L, FECHA_RESERVA, HORA)
        ));

        verifyNoInteractions(usuarioRepository, reservaRepository, paseRepository);
    }

    @Test
    void rechazaSesionConIdentificadorNoNumerico() {
        SesionDTO sesion = new SesionDTO("token", null, "uid-no-numerico", null, null, Perfil.PACIENTE);

        assertThrows(ReservaNoPermitidaException.class, () -> reservaService.reservarOrden(
                sesion, new ReservaRequest(18L, FECHA_RESERVA, HORA)
        ));

        verifyNoInteractions(usuarioRepository, reservaRepository, paseRepository);
    }

    @Test
    void rechazaSesionSinUsuarioLocal() {
        when(usuarioRepository.findById(42L)).thenReturn(Optional.empty());

        assertThrows(ReservaNoPermitidaException.class, () -> reservaService.reservarOrden(
                sesionPaciente(), new ReservaRequest(18L, FECHA_RESERVA, HORA)
        ));

        verifyNoInteractions(reservaRepository, paseRepository);
    }

    @Test
    void rechazaUsuarioLocalQueNoEsPaciente() {
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(new Usuario()));

        assertThrows(ReservaNoPermitidaException.class, () -> reservaService.reservarOrden(
                sesionPaciente(), new ReservaRequest(18L, FECHA_RESERVA, HORA)
        ));

        verifyNoInteractions(reservaRepository, paseRepository);
    }

    @Test
    void rechazaPacienteInactivoONoRegistrado() {
        Paciente inactivo = pacienteAutenticado();
        inactivo.setActivo(false);
        assertPacienteNoPuedeReservar(inactivo);

        Paciente noRegistrado = pacienteAutenticado();
        noRegistrado.setRegistrado(false);
        assertPacienteNoPuedeReservar(noRegistrado);
    }

    @Test
    void rechazaTurnoInexistente() {
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(pacienteAutenticado()));
        when(reservaRepository.bloquearTurnoParaReserva(18L)).thenReturn(Optional.empty());

        assertThrows(TurnoInexistenteException.class, () -> reservaService.reservarOrden(
                sesionPaciente(), new ReservaRequest(18L, FECHA_RESERVA, HORA)
        ));

        verify(reservaRepository, never()).contarReservasActivas(18L, FECHA_RESERVA);
    }

    @Test
    void rechazaFechasPasadasYQueNoCoincidenConElDiaDelTurno() {
        prepararPacienteYTurno(turno(3, false));

        assertThrows(TurnoInexistenteException.class, () -> reservaService.reservarOrden(
                sesionPaciente(), new ReservaRequest(18L, FECHA_RESERVA.minusDays(1), HORA)
        ));
        assertThrows(TurnoInexistenteException.class, () -> reservaService.reservarOrden(
                sesionPaciente(), new ReservaRequest(18L, FECHA_RESERVA.plusDays(1), HORA)
        ));

        verify(reservaRepository, never()).contarReservasActivas(18L, FECHA_RESERVA);
        verify(reservaRepository, never()).save(any(ReservaOrden.class));
    }

    @Test
    void rechazaTurnoSuspendidoYFechaDesdeQueRigeLaSuspension() {
        TurnoSemanal suspendido = turno(3, false);
        suspendido.setEstadoTurno(EstadoTurno.SUSPENDIDO_PERMANENTE);
        prepararPacienteYTurno(suspendido);

        assertThrows(TurnoInexistenteException.class, () -> reservaService.reservarOrden(
                sesionPaciente(), new ReservaRequest(18L, FECHA_RESERVA, HORA)
        ));
        verify(reservaRepository, never()).contarReservasActivas(18L, FECHA_RESERVA);

        TurnoSemanal porSuspender = turno(3, false);
        porSuspender.setFechaSuspension(FECHA_RESERVA);
        prepararPacienteYTurno(porSuspender);
        assertThrows(TurnoInexistenteException.class, () -> reservaService.reservarOrden(
                sesionPaciente(), new ReservaRequest(18L, FECHA_RESERVA, HORA)
        ));
    }

    @Test
    void turnoSuspendidoPermiteReservasAnterioresALaFechaDeVigencia() {
        TurnoSemanal suspendido = turno(3, false);
        suspendido.setEstadoTurno(EstadoTurno.SUSPENDIDO_TEMPORAL);
        suspendido.setFechaSuspension(FECHA_RESERVA.plusWeeks(1));
        prepararPacienteYTurno(suspendido);
        when(especialidadRepository.bloquearPorId(3L)).thenReturn(Optional.of(suspendido.getEspecialidad()));
        when(reservaRepository.contarReservasActivas(18L, FECHA_RESERVA)).thenReturn(0L);
        when(reservaRepository.numerosEnUso(18L, FECHA_RESERVA)).thenReturn(List.of());
        when(reservaRepository.save(any(ReservaOrden.class))).thenAnswer(invocation -> {
            ReservaOrden reserva = invocation.getArgument(0);
            reserva.setId(73L);
            return reserva;
        });

        ReservaDTO response = reservaService.reservarOrden(
                sesionPaciente(), new ReservaRequest(18L, FECHA_RESERVA, HORA)
        );

        assertEquals(EstadoReserva.RESERVADO, response.estado());
        verify(reservaRepository).save(any(ReservaOrden.class));
    }

    @Test
    void rechazaTurnoSinMedicoOEspecialidadConfigurados() {
        TurnoSemanal sinMedico = turno(3, false);
        sinMedico.setMedico(null);
        prepararPacienteYTurno(sinMedico);

        assertThrows(TurnoInexistenteException.class, () -> reservaService.reservarOrden(
                sesionPaciente(), new ReservaRequest(18L, FECHA_RESERVA, HORA)
        ));

        TurnoSemanal sinEspecialidad = turno(3, false);
        sinEspecialidad.setEspecialidad(null);
        prepararPacienteYTurno(sinEspecialidad);
        assertThrows(TurnoInexistenteException.class, () -> reservaService.reservarOrden(
                sesionPaciente(), new ReservaRequest(18L, FECHA_RESERVA, HORA)
        ));
    }

    @Test
    void noConsultaPaseCuandoLaEspecialidadNoLoRequiere() {
        TurnoSemanal turno = turno(3, false);
        prepararPacienteYTurno(turno);
        when(especialidadRepository.bloquearPorId(3L)).thenReturn(Optional.of(turno.getEspecialidad()));
        when(reservaRepository.contarReservasActivas(18L, FECHA_RESERVA)).thenReturn(0L);
        when(reservaRepository.numerosEnUso(18L, FECHA_RESERVA)).thenReturn(List.of());
        when(reservaRepository.save(any(ReservaOrden.class))).thenAnswer(invocation -> {
            ReservaOrden reserva = invocation.getArgument(0);
            reserva.setId(73L);
            return reserva;
        });

        reservaService.reservarOrden(sesionPaciente(), new ReservaRequest(18L, FECHA_RESERVA, HORA));

        verifyNoInteractions(paseRepository);
    }

    @Test
    void usaElIdDeBaseDeDatosParaCadaReserva() {
        TurnoSemanal turno = turno(3, false);
        prepararPacienteYTurno(turno);
        when(especialidadRepository.bloquearPorId(3L)).thenReturn(Optional.of(turno.getEspecialidad()));
        when(reservaRepository.contarReservasActivas(18L, FECHA_RESERVA)).thenReturn(0L, 1L);
        when(reservaRepository.numerosEnUso(18L, FECHA_RESERVA)).thenReturn(List.of(), List.of(1));
        when(reservaRepository.save(any(ReservaOrden.class))).thenAnswer(invocation -> {
            ReservaOrden reserva = invocation.getArgument(0);
            reserva.setId((long) reserva.getNumero());
            return reserva;
        });

        ReservaDTO primera = reservaService.reservarOrden(sesionPaciente(), new ReservaRequest(18L, FECHA_RESERVA, HORA));
        ReservaDTO segunda = reservaService.reservarOrden(sesionPaciente(), new ReservaRequest(18L, FECHA_RESERVA, HORA));

        assertEquals(1L, primera.id());
        assertEquals(2L, segunda.id());
        assertEquals(1, primera.numeroEnTurno());
        assertEquals(2, segunda.numeroEnTurno());
    }

    @Test
    void asignaElMenorNumeroLibreYReutilizaLosDeReservasCanceladas() {
        TurnoSemanal turno = turno(10, false);
        prepararPacienteYTurno(turno);
        when(especialidadRepository.bloquearPorId(3L)).thenReturn(Optional.of(turno.getEspecialidad()));
        when(reservaRepository.contarReservasActivas(18L, FECHA_RESERVA)).thenReturn(2L);
        // números ocupados por reservas activas; los de las canceladas ya no figuran
        when(reservaRepository.numerosEnUso(18L, FECHA_RESERVA)).thenReturn(
                List.of(2, 3), List.of(1, 3), List.of(1, 2), List.of(1, 2, 3, 5), List.of());
        when(reservaRepository.save(any(ReservaOrden.class))).thenAnswer(invocation -> invocation.getArgument(0));

        int[] asignados = new int[5];
        for (int i = 0; i < asignados.length; i++) {
            asignados[i] = reservaService.reservarOrden(
                    sesionPaciente(), new ReservaRequest(18L, FECHA_RESERVA, HORA)).numeroEnTurno();
        }

        assertEquals(1, asignados[0]); // se liberó el 1
        assertEquals(2, asignados[1]); // se liberó el 2
        assertEquals(3, asignados[2]); // sin huecos: sigue el siguiente
        assertEquals(4, asignados[3]); // el primer hueco, no el máximo + 1
        assertEquals(1, asignados[4]); // turno sin reservas activas
    }

    private void assertPacienteNoPuedeReservar(Paciente paciente) {
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(paciente));

        assertThrows(ReservaNoPermitidaException.class, () -> reservaService.reservarOrden(
                sesionPaciente(), new ReservaRequest(18L, FECHA_RESERVA, HORA)
        ));

        verify(reservaRepository, never()).bloquearTurnoParaReserva(18L);
    }

    @Test
    void rechazaSegundaReservaDelMismoPacienteEnElMismoTurnoYFecha() {
        TurnoSemanal turno = turno(4, false);
        prepararPacienteYTurno(turno);
        when(especialidadRepository.bloquearPorId(3L)).thenReturn(Optional.of(turno.getEspecialidad()));
        when(reservaRepository.existeReservaActivaDelPaciente(42L, 18L, FECHA_RESERVA)).thenReturn(true);

        assertThrows(ReservaNoPermitidaException.class, () -> reservaService.reservarOrden(
                sesionPaciente(), new ReservaRequest(18L, FECHA_RESERVA, HORA)
        ));

        verify(reservaRepository, never()).save(any(ReservaOrden.class));
    }

    @Test
    void rechazaTurnoDeHoySiYaNoLlegaAPresentarseConQuinceMinutos() {
        LocalDate hoy = LocalDate.of(2026, 10, 20);
        // Franja elegida 9:30 → corte de ventanilla 9:15; a las 9:16 ya no llega.
        reservaService.setReloj(relojEn(hoy, java.time.LocalTime.of(9, 16)));
        TurnoSemanal turno = turno(4, false);
        turno.setDia(diaSemana(hoy));
        prepararPacienteYTurno(turno);

        TurnoInexistenteException excepcion = assertThrows(TurnoInexistenteException.class,
                () -> reservaService.reservarOrden(sesionPaciente(), new ReservaRequest(18L, hoy, HORA))
        );

        assertEquals(
                "El turno de hoy ya no admite reservas: no queda tiempo para presentarse en ventanilla.",
                excepcion.getMessage()
        );
        verify(reservaRepository, never()).save(any(ReservaOrden.class));
    }

    @Test
    void aceptaTurnoDeHoyConTiempoParaPresentarseEnVentanilla() {
        LocalDate hoy = LocalDate.of(2026, 10, 20);
        reservaService.setReloj(relojEn(hoy, java.time.LocalTime.of(8, 44)));
        TurnoSemanal turno = turno(4, false);
        turno.setDia(diaSemana(hoy));
        prepararPacienteYTurno(turno);
        when(especialidadRepository.bloquearPorId(3L)).thenReturn(Optional.of(turno.getEspecialidad()));
        when(reservaRepository.save(any(ReservaOrden.class))).thenAnswer(invocation -> invocation.getArgument(0));

        ReservaDTO response = reservaService.reservarOrden(sesionPaciente(), new ReservaRequest(18L, hoy, HORA));

        assertEquals(hoy, response.fecha());
        assertEquals(1, response.numeroEnTurno());
    }

    @Test
    void aceptaTurnoDeHoyYaIniciadoSiLaFranjaElegidaAunDaTiempoDeVentanilla() {
        // RN-06 + D-5: aunque el turno empezó (9:00) y pasó la fecha/hora, la franja
        // elegida (11:00) todavía deja más de 15 minutos de ventanilla → se acepta.
        LocalDate hoy = LocalDate.of(2026, 10, 20);
        reservaService.setReloj(relojEn(hoy, java.time.LocalTime.of(10, 0)));
        TurnoSemanal turno = turno(4, false);
        turno.setDia(diaSemana(hoy));
        prepararPacienteYTurno(turno);
        when(especialidadRepository.bloquearPorId(3L)).thenReturn(Optional.of(turno.getEspecialidad()));
        when(reservaRepository.save(any(ReservaOrden.class))).thenAnswer(invocation -> invocation.getArgument(0));

        ReservaDTO response = reservaService.reservarOrden(
                sesionPaciente(), new ReservaRequest(18L, hoy, LocalTime.of(11, 0))
        );

        assertEquals(hoy, response.fecha());
        assertEquals(1, response.numeroEnTurno());
    }

    @Test
    void aceptaLaFranjaDeHoyExactamenteQuinceMinutosAntes() {
        // RN-06: "al menos 15 minutos antes" incluye el borde exacto, con la misma
        // semántica de la emisión de la orden (now.isAfter(corte) rechaza).
        LocalDate hoy = LocalDate.of(2026, 10, 20);
        reservaService.setReloj(relojEn(hoy, java.time.LocalTime.of(9, 15)));
        TurnoSemanal turno = turno(4, false);
        turno.setDia(diaSemana(hoy));
        prepararPacienteYTurno(turno);
        when(especialidadRepository.bloquearPorId(3L)).thenReturn(Optional.of(turno.getEspecialidad()));
        when(reservaRepository.save(any(ReservaOrden.class))).thenAnswer(invocation -> invocation.getArgument(0));

        ReservaDTO response = reservaService.reservarOrden(sesionPaciente(), new ReservaRequest(18L, hoy, HORA));

        assertEquals(hoy, response.fecha());
    }

    @Test
    void rechazaLaFranjaDeHoyConMenosDeQuinceMinutosParaPresentarse() {
        LocalDate hoy = LocalDate.of(2026, 10, 20);
        // Franja 9:30 con 14:59 de margen (ahora 9:15:01) → ya no llega a ventanilla.
        reservaService.setReloj(relojEn(hoy, java.time.LocalTime.of(9, 15, 1)));
        TurnoSemanal turno = turno(4, false);
        turno.setDia(diaSemana(hoy));
        prepararPacienteYTurno(turno);

        assertThrows(TurnoInexistenteException.class,
                () -> reservaService.reservarOrden(sesionPaciente(), new ReservaRequest(18L, hoy, HORA))
        );

        verify(reservaRepository, never()).save(any(ReservaOrden.class));
    }

    @Test
    void emitirOrdenGeneraPdfMarcaReservaYConsumePase() {
        LocalDate hoy = LocalDate.of(2026, 10, 20);
        reservaService.setReloj(relojEn(hoy, java.time.LocalTime.of(8, 45)));
        Funcionario funcionario = new Funcionario();
        funcionario.setId(7L);
        funcionario.setActivo(true);
        Pase pase = new Pase();
        pase.setId(15L);
        pase.setEstado(EstadoPase.EN_USO);
        ReservaOrden reserva = reservaParaEmision(hoy);
        reserva.setPase(pase);

        when(usuarioRepository.findById(7L)).thenReturn(Optional.of(funcionario));
        when(reservaRepository.bloquearReservaParaEmision(73L)).thenReturn(Optional.of(reserva));
        when(paseRepository.bloquearPorId(15L)).thenReturn(Optional.of(pase));
        when(pdfGenerator.generarOrdenPdf(
                reserva, reserva.getTurno(), reserva.getPaciente(), reserva.getTurno().getMedico()
        )).thenReturn("%PDF-test".getBytes());
        when(reservaRepository.saveAndFlush(reserva)).thenReturn(reserva);

        OrdenDTO orden = reservaService.emitirOrden(sesionFuncionario(), 73L);

        assertEquals("orden-73.pdf", orden.nombreArchivo());
        assertEquals("%PDF-test", new String(orden.pdf()));
        assertEquals(EstadoReserva.EMITIDO, orden.reserva().estado());
        assertEquals(funcionario, reserva.getFuncionario());
        assertEquals(EstadoPase.CONSUMIDO, pase.getEstado());
        verify(paseRepository).save(pase);
        verify(reservaRepository).saveAndFlush(reserva);
    }

    @Test
    void emitirOrdenEvaluaLosQuinceMinutosContraLaHoraDeLaReserva() {
        LocalDate hoy = LocalDate.of(2026, 10, 20);
        reservaService.setReloj(relojEn(hoy, java.time.LocalTime.of(9, 30)));
        Funcionario funcionario = new Funcionario();
        funcionario.setId(7L);
        funcionario.setActivo(true);
        ReservaOrden reserva = reservaParaEmision(hoy);
        reserva.setHora(java.time.LocalTime.of(10, 0));

        when(usuarioRepository.findById(7L)).thenReturn(Optional.of(funcionario));
        when(reservaRepository.bloquearReservaParaEmision(73L)).thenReturn(Optional.of(reserva));
        when(pdfGenerator.generarOrdenPdf(
                reserva, reserva.getTurno(), reserva.getPaciente(), reserva.getTurno().getMedico()
        )).thenReturn("%PDF-test".getBytes());
        when(reservaRepository.saveAndFlush(reserva)).thenReturn(reserva);

        OrdenDTO orden = reservaService.emitirOrden(sesionFuncionario(), 73L);

        assertEquals(EstadoReserva.EMITIDO, orden.reserva().estado());
        verify(pdfGenerator).generarOrdenPdf(
                reserva, reserva.getTurno(), reserva.getPaciente(), reserva.getTurno().getMedico()
        );
    }

    @Test
    void buscarPendientesDeEmisionFiltraPorNombreCiYMedicoYDevuelveDatosDePantalla() {
        LocalDate hoy = LocalDate.of(2026, 10, 20);
        reservaService.setReloj(relojEn(hoy, java.time.LocalTime.of(8, 0)));
        Funcionario funcionario = new Funcionario();
        funcionario.setId(7L);
        funcionario.setActivo(true);
        ReservaOrden reserva = reservaParaEmision(hoy);
        Consultorio consultorio = new Consultorio();
        consultorio.setNumero(3);
        reserva.getTurno().setConsultorio(consultorio);
        reserva.getTurno().getMedico().setNombre("Orlando");
        reserva.getTurno().getMedico().setApellido("Fernández");
        reserva.getTurno().getEspecialidad().setNombre("Terapia");
        when(usuarioRepository.findById(7L)).thenReturn(Optional.of(funcionario));
        when(reservaRepository.buscarPendientesDeEmision(
                hoy, null, "Ana", "123", "Orlando", PageRequest.of(0, 20)
        )).thenReturn(new PageImpl<>(List.of(reserva), PageRequest.of(0, 20), 1));

        var pagina = reservaService.buscarPendientesDeEmision(
                sesionFuncionario(), null, " Ana ", "123", "Orlando", PageRequest.of(0, 20)
        );

        ReservaParaEmisionDTO resultado = pagina.getContent().getFirst();
        assertEquals(1, pagina.getTotalElements());
        assertEquals(73L, resultado.identificador());
        assertEquals(2, resultado.numero());
        assertEquals("Ana Pérez", resultado.paciente());
        assertEquals("12345678", resultado.cedula());
        assertEquals("Terapia", resultado.especialidad());
        assertEquals("Orlando Fernández", resultado.medico());
        assertEquals("Consultorio 3", resultado.consultorio());
        assertEquals(EstadoReserva.RESERVADO, resultado.estado());
        verify(reservaRepository).buscarPendientesDeEmision(
                hoy, null, "Ana", "123", "Orlando", PageRequest.of(0, 20)
        );
    }

    @Test
    void emitirOrdenRechazaOrdenDeOtraFechaSinGenerarPdf() {
        LocalDate hoy = LocalDate.of(2026, 10, 20);
        reservaService.setReloj(relojEn(hoy, java.time.LocalTime.of(8, 0)));
        Funcionario funcionario = new Funcionario();
        funcionario.setId(7L);
        funcionario.setActivo(true);
        when(usuarioRepository.findById(7L)).thenReturn(Optional.of(funcionario));
        when(reservaRepository.bloquearReservaParaEmision(73L))
                .thenReturn(Optional.of(reservaParaEmision(hoy.plusDays(1))));

        assertThrows(OrdenFechaInvalidaException.class,
                () -> reservaService.emitirOrden(sesionFuncionario(), 73L));

        verifyNoInteractions(pdfGenerator);
        verify(reservaRepository, never()).saveAndFlush(any(ReservaOrden.class));
    }

    @Test
    void emitirOrdenRechazaPresentacionConMenosDeQuinceMinutos() {
        LocalDate hoy = LocalDate.of(2026, 10, 20);
        reservaService.setReloj(relojEn(hoy, java.time.LocalTime.of(8, 46)));
        Funcionario funcionario = new Funcionario();
        funcionario.setId(7L);
        funcionario.setActivo(true);
        when(usuarioRepository.findById(7L)).thenReturn(Optional.of(funcionario));
        when(reservaRepository.bloquearReservaParaEmision(73L))
                .thenReturn(Optional.of(reservaParaEmision(hoy)));

        assertThrows(PresentacionFueraDePlazoException.class,
                () -> reservaService.emitirOrden(sesionFuncionario(), 73L));

        verifyNoInteractions(pdfGenerator);
        verify(reservaRepository, never()).saveAndFlush(any(ReservaOrden.class));
    }

    @Test
    void emitirOrdenPermiteFranjaElegidaFuturaAunqueElTurnoYaInicio() {
        // RN-06: la ventana se mide contra la franja elegida (11:00), no contra el
        // inicio del turno (9:00): a las 10:00 el paciente todavía emite su orden.
        LocalDate hoy = LocalDate.of(2026, 10, 20);
        reservaService.setReloj(relojEn(hoy, java.time.LocalTime.of(10, 0)));
        Funcionario funcionario = new Funcionario();
        funcionario.setId(7L);
        funcionario.setActivo(true);
        ReservaOrden reserva = reservaParaEmision(hoy, java.time.LocalTime.of(11, 0));

        when(usuarioRepository.findById(7L)).thenReturn(Optional.of(funcionario));
        when(reservaRepository.bloquearReservaParaEmision(73L)).thenReturn(Optional.of(reserva));
        when(pdfGenerator.generarOrdenPdf(
                reserva, reserva.getTurno(), reserva.getPaciente(), reserva.getTurno().getMedico()
        )).thenReturn("%PDF-test".getBytes());
        when(reservaRepository.saveAndFlush(reserva)).thenReturn(reserva);

        OrdenDTO orden = reservaService.emitirOrden(sesionFuncionario(), 73L);

        assertEquals("%PDF-test", new String(orden.pdf()));
        assertEquals(EstadoReserva.EMITIDO, orden.reserva().estado());
    }

    @Test
    void emitirOrdenReservaLegadaSinHoraConservaCortePorInicioDeTurno() {
        // Datos legados sin hora: el corte vuelve a medirse contra el inicio del turno.
        LocalDate hoy = LocalDate.of(2026, 10, 20);
        reservaService.setReloj(relojEn(hoy, java.time.LocalTime.of(9, 16)));
        Funcionario funcionario = new Funcionario();
        funcionario.setId(7L);
        funcionario.setActivo(true);
        ReservaOrden reserva = reservaParaEmision(hoy);
        reserva.setHora(null);

        when(usuarioRepository.findById(7L)).thenReturn(Optional.of(funcionario));
        when(reservaRepository.bloquearReservaParaEmision(73L)).thenReturn(Optional.of(reserva));

        assertThrows(PresentacionFueraDePlazoException.class,
                () -> reservaService.emitirOrden(sesionFuncionario(), 73L));

        verifyNoInteractions(pdfGenerator);
        verify(reservaRepository, never()).saveAndFlush(any(ReservaOrden.class));
    }

    @Test
    void emitirOrdenSoloPermiteFuncionarios() {
        assertThrows(AccesoNoAutorizadoException.class,
                () -> reservaService.emitirOrden(sesionPaciente(), 73L));

        verifyNoInteractions(reservaRepository, pdfGenerator);
    }

    @Test
    void emitirOrdenInexistenteDevuelveErrorDeDominio() {
        Funcionario funcionario = new Funcionario();
        funcionario.setId(7L);
        funcionario.setActivo(true);
        when(usuarioRepository.findById(7L)).thenReturn(Optional.of(funcionario));
        when(reservaRepository.bloquearReservaParaEmision(73L)).thenReturn(Optional.empty());

        assertThrows(OrdenInexistenteException.class,
                () -> reservaService.emitirOrden(sesionFuncionario(), 73L));

        verifyNoInteractions(pdfGenerator);
    }

    private ReservaOrden reservaParaEmision(LocalDate fecha) {
        return reservaParaEmision(fecha, java.time.LocalTime.of(9, 0));
    }

    private ReservaOrden reservaParaEmision(LocalDate fecha, LocalTime hora) {
        Paciente paciente = pacienteAutenticado();
        paciente.setNombre("Ana");
        paciente.setApellido("Pérez");
        paciente.setDni("12345678");
        TurnoSemanal turno = turno(4, false);
        turno.setHoraInicio(java.time.LocalTime.of(9, 0));

        ReservaOrden reserva = new ReservaOrden();
        reserva.setId(73L);
        reserva.setFecha(fecha);
        reserva.setHora(hora);
        reserva.setNumero(2);
        reserva.setPaciente(paciente);
        reserva.setTurno(turno);
        reserva.setEstado(EstadoReserva.RESERVADO);
        return reserva;
    }

    private SesionDTO sesionFuncionario() {
        return new SesionDTO("token", null, "7", "funcionario@example.uy", "Funcionario", Perfil.FUNCIONARIO);
    }

    private java.time.Clock relojEn(LocalDate fecha, java.time.LocalTime hora) {
        ZoneId zona = ZoneId.of("America/Montevideo");
        return java.time.Clock.fixed(fecha.atTime(hora).atZone(zona).toInstant(), zona);
    }

    private void prepararPacienteYTurno(TurnoSemanal turno) {
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(pacienteAutenticado()));
        when(reservaRepository.bloquearTurnoParaReserva(18L)).thenReturn(Optional.of(turno));
    }
    private SesionDTO sesionPaciente() {
        return new SesionDTO("token", null, "42", "ana@example.uy", "Ana Pérez", Perfil.PACIENTE);
    }

    private Paciente pacienteAutenticado() {
        Paciente paciente = new Paciente();
        paciente.setId(42L);
        paciente.setRegistrado(true);
        paciente.setActivo(true);
        return paciente;
    }

    private TurnoSemanal turno(int cupos, boolean requierePase) {
        Especialidad especialidad = new Especialidad();
        especialidad.setId(3L);
        especialidad.setRequierePase(requierePase);

        Medico medico = new Medico();
        medico.setId(9L);

        TurnoSemanal turno = new TurnoSemanal();
        turno.setId(18L);
        turno.setDia(diaSemana(FECHA_RESERVA));
        turno.setEstadoTurno(EstadoTurno.HABILITADO);
        turno.setCantidadCupos(cupos);
        turno.setHoraInicio(java.time.LocalTime.of(9, 0));
        turno.setHoraFin(java.time.LocalTime.of(12, 0));
        turno.setMedico(medico);
        turno.setEspecialidad(especialidad);
        return turno;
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
}
