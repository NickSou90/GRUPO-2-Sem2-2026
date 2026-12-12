package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.AgregarPasesRequest;
import com.grupo2_sem2_2026.medisync.dto.ConsultaDetalleDTO;
import com.grupo2_sem2_2026.medisync.dto.ConsultaRealizadaDTO;
import com.grupo2_sem2_2026.medisync.dto.PaseSolicitadoRequest;
import com.grupo2_sem2_2026.medisync.repository.PaseRepository;
import org.mockito.ArgumentCaptor;
import org.springframework.data.domain.Sort;
import com.grupo2_sem2_2026.medisync.dto.ConsultaResumenDTO;
import com.grupo2_sem2_2026.medisync.dto.FiltroHistoriaClinica;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.ConsultaInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.model.Consulta;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.Medico;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import com.grupo2_sem2_2026.medisync.repository.ConsultaRepository;
import com.grupo2_sem2_2026.medisync.repository.ReservaRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.security.access.AccessDeniedException;

import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

/** RF-14 — Acceso del médico a la historia clínica de sus pacientes. */
@ExtendWith(MockitoExtension.class)
class HistoriaClinicaDelMedicoTest {

    private static final ZoneId MONTEVIDEO = ZoneId.of("America/Montevideo");
    private static final LocalDate HOY = LocalDate.of(2026, 11, 2);
    private static final Long MEDICO_ID = 9L;
    private static final Long PACIENTE_ID = 42L;

    @Mock
    private UsuarioRepository usuarioRepository;
    @Mock
    private ReservaRepository reservaRepository;
    @Mock
    private ConsultaRepository consultaRepository;
    @Mock
    private NotificacionService notificacionService;
    @Mock
    private PaseRepository paseRepository;
    @Mock
    private OtorgadorDePases otorgadorDePases;

    @InjectMocks
    private HistoriaClinicaService historiaClinicaService;

    @BeforeEach
    void fijarReloj() {
        historiaClinicaService.setReloj(Clock.fixed(Instant.parse("2026-11-02T15:00:00Z"), MONTEVIDEO));
    }

    @Test
    void medicoHabilitadoVeLaHistoriaCompletaDelPacienteConLosFiltros() {
        prepararMedico();
        when(reservaRepository.pacienteReservoConMedico(MEDICO_ID, PACIENTE_ID)).thenReturn(true);
        when(consultaRepository.buscarHistoriaDelPaciente(any(), any(), any(), any(), any()))
                .thenReturn(new PageImpl<>(List.of(consulta(otroMedico())), PageRequest.of(0, 20), 1));

        Page<ConsultaResumenDTO> pagina = historiaClinicaService.listarHistoriaClinicaDePaciente(
                sesionMedico(), new FiltroHistoriaClinica(3L, null, null, null, PACIENTE_ID), PageRequest.of(0, 20));

        verify(consultaRepository).buscarHistoriaDelPaciente(
                eq(PACIENTE_ID), eq(3L), isNull(), isNull(), any(Pageable.class));
        // la consulta la atendió otro médico: la historia es completa
        assertEquals("Luis Gómez", pagina.getContent().get(0).nombreMedico());
    }

    @Test
    void medicoSinRelacionConElPacienteNoVeSuHistoria() {
        prepararMedico();
        when(reservaRepository.pacienteReservoConMedico(MEDICO_ID, PACIENTE_ID)).thenReturn(false);

        assertThrows(AccessDeniedException.class, () -> historiaClinicaService.listarHistoriaClinicaDePaciente(
                sesionMedico(), new FiltroHistoriaClinica(null, null, null, null, PACIENTE_ID), null));

        verify(consultaRepository, never()).buscarHistoriaDelPaciente(any(), any(), any(), any(), any());
    }

    @Test
    void rechazaPacienteAusenteYRangoInvertido() {
        prepararMedico();
        when(reservaRepository.pacienteReservoConMedico(MEDICO_ID, PACIENTE_ID)).thenReturn(true);

        assertThrows(DatosInvalidosException.class, () -> historiaClinicaService.listarHistoriaClinicaDePaciente(
                sesionMedico(), new FiltroHistoriaClinica(null, null, null, null, null), null));
        assertThrows(DatosInvalidosException.class, () -> historiaClinicaService.listarHistoriaClinicaDePaciente(
                sesionMedico(),
                new FiltroHistoriaClinica(null, HOY, HOY.minusDays(1), null, PACIENTE_ID), null));
    }

    @Test
    void laHistoriaDeUnPacienteEsSoloParaMedicos() {
        SesionDTO paciente = new SesionDTO("t", null, "42", "a@x.uy", "Ana", Perfil.PACIENTE);

        assertThrows(AccesoNoAutorizadoException.class, () -> historiaClinicaService.listarHistoriaClinicaDePaciente(
                null, new FiltroHistoriaClinica(null, null, null, null, PACIENTE_ID), null));
        assertThrows(AccesoNoAutorizadoException.class, () -> historiaClinicaService.listarHistoriaClinicaDePaciente(
                paciente, new FiltroHistoriaClinica(null, null, null, null, PACIENTE_ID), null));

        verifyNoInteractions(consultaRepository, reservaRepository);
    }

    @Test
    void medicoHabilitadoVeElDetalleDeUnaConsultaDeOtroMedico() {
        prepararMedico();
        when(consultaRepository.buscarDetalle(5L)).thenReturn(Optional.of(consulta(otroMedico())));
        when(reservaRepository.pacienteReservoConMedico(MEDICO_ID, PACIENTE_ID)).thenReturn(true);

        ConsultaDetalleDTO detalle = historiaClinicaService.obtenerDetalleConsulta(sesionMedico(), 5L);

        assertEquals(5L, detalle.id());
        assertEquals("Luis", detalle.medico().nombre());
        assertEquals("Hipertensión leve", detalle.diagnostico());
        verify(consultaRepository, never()).buscarDetalleDelPaciente(any(), any());
    }

    @Test
    void elDetalleDeUnPacienteAjenoRespondeIgualQueUnaConsultaInexistente() {
        prepararMedico();
        when(consultaRepository.buscarDetalle(5L)).thenReturn(Optional.of(consulta(otroMedico())));
        when(reservaRepository.pacienteReservoConMedico(MEDICO_ID, PACIENTE_ID)).thenReturn(false);
        when(consultaRepository.buscarDetalle(99L)).thenReturn(Optional.empty());

        ConsultaInexistenteException ajena = assertThrows(ConsultaInexistenteException.class,
                () -> historiaClinicaService.obtenerDetalleConsulta(sesionMedico(), 5L));
        ConsultaInexistenteException inexistente = assertThrows(ConsultaInexistenteException.class,
                () -> historiaClinicaService.obtenerDetalleConsulta(sesionMedico(), 99L));

        assertEquals(inexistente.getMessage(), ajena.getMessage());
    }

    private void prepararMedico() {
        Medico medico = new Medico();
        medico.setId(MEDICO_ID);
        medico.setActivo(true);
        when(usuarioRepository.findById(MEDICO_ID)).thenReturn(Optional.of(medico));
    }

    private SesionDTO sesionMedico() {
        return new SesionDTO("token", null, MEDICO_ID.toString(), "marta@medisync.uy", "Marta Suárez", Perfil.MEDICO);
    }

    private Medico otroMedico() {
        Medico medico = new Medico();
        medico.setId(10L);
        medico.setNombre("Luis");
        medico.setApellido("Gómez");
        return medico;
    }

    // --- «Crear consulta»: reservas emitidas sin consulta ---------------------------

    @Test
    void listaLasReservasEmitidasSinConsultaDelMedicoHastaHoy() {
        prepararMedico();
        ReservaOrden reserva = consulta(otroMedico()).getReserva();
        reserva.setNumero(4);
        reserva.setHora(java.time.LocalTime.of(9, 30));
        reserva.getTurno().setId(11L);
        com.grupo2_sem2_2026.medisync.model.Consultorio consultorio =
                new com.grupo2_sem2_2026.medisync.model.Consultorio();
        consultorio.setNumero(3);
        reserva.getTurno().setConsultorio(consultorio);
        reserva.getPaciente().setNombre("Ana");
        reserva.getPaciente().setApellido("Pérez");
        reserva.getPaciente().setDni("12345678");
        when(reservaRepository.buscarEmitidasSinConsultaDelMedico(MEDICO_ID, HOY)).thenReturn(List.of(reserva));

        var reservas = historiaClinicaService.listarReservasParaConsulta(sesionMedico());

        assertEquals(1, reservas.size());
        var dto = reservas.get(0);
        assertEquals(73L, dto.reservaId());
        assertEquals(11L, dto.turnoId());
        assertEquals(HOY.minusDays(30), dto.fecha());
        assertEquals(java.time.LocalTime.of(9, 30), dto.hora());
        assertEquals(4, dto.numeroEnTurno());
        assertEquals(PACIENTE_ID, dto.pacienteId());
        assertEquals("Ana Pérez", dto.nombrePaciente());
        assertEquals("12345678", dto.cedulaPaciente());
        assertEquals("Cardiología", dto.especialidad());
        assertEquals("Consultorio 3", dto.consultorio());
    }

    @Test
    void soloUnMedicoPuedeListarLasReservasParaConsulta() {
        SesionDTO paciente = new SesionDTO("token", null, "42", "ana@example.uy", "Ana", Perfil.PACIENTE);

        assertThrows(AccesoNoAutorizadoException.class,
                () -> historiaClinicaService.listarReservasParaConsulta(paciente));
        verifyNoInteractions(reservaRepository);
    }

    // --- «Otorgar pase»: consultas realizadas y sus pases -------------------------

    @Test
    void listaSusConsultasRealizadasConCuantosPasesOriginaron() {
        prepararMedico();
        Medico yo = new Medico();
        yo.setId(MEDICO_ID);
        Consulta consulta = consulta(yo);
        consulta.setMotivo("Dolor");
        consulta.getReserva().getPaciente().setNombre("Ana");
        consulta.getReserva().getPaciente().setApellido("Pérez");
        consulta.getReserva().getPaciente().setDni("12345678");
        when(consultaRepository.buscarRealizadasDelMedico(eq(MEDICO_ID), eq("ana"), eq(HOY), any()))
                .thenReturn(new PageImpl<>(List.of(consulta), PageRequest.of(0, 20), 1));
        when(paseRepository.contarPorConsulta(List.of(5L))).thenReturn(List.<Object[]>of(new Object[]{5L, 2L}));

        Page<ConsultaRealizadaDTO> pagina = historiaClinicaService.listarConsultasRealizadas(
                sesionMedico(), "ana", HOY, PageRequest.of(0, 20));

        ConsultaRealizadaDTO dto = pagina.getContent().get(0);
        assertEquals(5L, dto.consultaId());
        assertEquals("Ana Pérez", dto.nombrePaciente());
        assertEquals("12345678", dto.cedulaPaciente());
        assertEquals(3L, dto.especialidadId());
        assertEquals("Dolor", dto.motivoConsulta());
        assertEquals("Hipertensión leve", dto.diagnostico());
        assertEquals(2L, dto.cantidadPases());
        // de la más reciente a la más vieja
        ArgumentCaptor<Pageable> orden = ArgumentCaptor.forClass(Pageable.class);
        verify(consultaRepository).buscarRealizadasDelMedico(any(), any(), any(), orden.capture());
        assertEquals(Sort.Direction.DESC, orden.getValue().getSort().getOrderFor("reserva.fecha").getDirection());
    }

    @Test
    void lasConsultasRealizadasRespetanElOrdenPedido() {
        prepararMedico();
        when(consultaRepository.buscarRealizadasDelMedico(eq(MEDICO_ID), any(), any(), any()))
                .thenReturn(new PageImpl<>(List.of(), PageRequest.of(1, 10), 0));
        Sort porPaciente = Sort.by(Sort.Direction.ASC, "reserva.paciente.nombre", "reserva.paciente.apellido");

        historiaClinicaService.listarConsultasRealizadas(sesionMedico(), null, null,
                PageRequest.of(1, 10, porPaciente));

        ArgumentCaptor<Pageable> pagina = ArgumentCaptor.forClass(Pageable.class);
        verify(consultaRepository).buscarRealizadasDelMedico(any(), any(), any(), pagina.capture());
        assertEquals(PageRequest.of(1, 10, porPaciente), pagina.getValue());
    }

    @Test
    void agregaPasesASuConsultaSinTocarLosDatosClinicos() {
        prepararMedico();
        Medico yo = new Medico();
        yo.setId(MEDICO_ID);
        Consulta consulta = consulta(yo);
        consulta.getReserva().getPaciente().setDni("12345678");
        Paciente paciente = consulta.getReserva().getPaciente();
        paciente.setActivo(true);
        when(consultaRepository.buscarDetalle(5L)).thenReturn(Optional.of(consulta));
        when(usuarioRepository.bloquearPacientePorCi("12345678")).thenReturn(Optional.of(paciente));
        List<PaseSolicitadoRequest> pedidos = List.of(new PaseSolicitadoRequest(4L, 1));

        historiaClinicaService.agregarPases(sesionMedico(), 5L, new AgregarPasesRequest(pedidos));

        verify(otorgadorDePases).otorgar(consulta, paciente, pedidos, HOY);
        verify(paseRepository).buscarDeConsulta(5L);
        verify(consultaRepository, never()).save(any());
    }

    @Test
    void noVeNiAgregaPasesAConsultasDeOtroMedico() {
        prepararMedico();
        when(consultaRepository.buscarDetalle(5L)).thenReturn(Optional.of(consulta(otroMedico())));
        AgregarPasesRequest pedido = new AgregarPasesRequest(
                List.of(new PaseSolicitadoRequest(4L, 1)));

        assertThrows(ConsultaInexistenteException.class,
                () -> historiaClinicaService.agregarPases(sesionMedico(), 5L, pedido));
        assertThrows(ConsultaInexistenteException.class,
                () -> historiaClinicaService.listarPasesDeConsulta(sesionMedico(), 5L));
        assertThrows(DatosInvalidosException.class,
                () -> historiaClinicaService.agregarPases(sesionMedico(), 5L, new AgregarPasesRequest(List.of())));

        verifyNoInteractions(otorgadorDePases);
    }

    private Consulta consulta(Medico atendio) {
        Especialidad especialidad = new Especialidad();
        especialidad.setId(3L);
        especialidad.setNombre("Cardiología");
        TurnoSemanal turno = new TurnoSemanal();
        turno.setMedico(atendio);
        turno.setEspecialidad(especialidad);
        Paciente paciente = new Paciente();
        paciente.setId(PACIENTE_ID);
        ReservaOrden reserva = new ReservaOrden();
        reserva.setId(73L);
        reserva.setFecha(HOY.minusDays(30));
        reserva.setTurno(turno);
        reserva.setPaciente(paciente);
        Consulta consulta = new Consulta();
        consulta.setId(5L);
        consulta.setReserva(reserva);
        consulta.setDiagnostico("Hipertensión leve");
        return consulta;
    }
}
