package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.ConsultaDetalleDTO;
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

    @InjectMocks
    private HistoriaClinicaService historiaClinicaService;

    @BeforeEach
    void fijarReloj() {
        historiaClinicaService.setReloj(Clock.fixed(Instant.parse("2026-11-02T15:00:00Z"), MONTEVIDEO));
    }

    @Test
    void medicoHabilitadoVeLaHistoriaCompletaDelPacienteConLosFiltros() {
        prepararMedico();
        when(reservaRepository.medicoAtendioOTieneAgendado(MEDICO_ID, PACIENTE_ID, HOY)).thenReturn(true);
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
        when(reservaRepository.medicoAtendioOTieneAgendado(MEDICO_ID, PACIENTE_ID, HOY)).thenReturn(false);

        assertThrows(AccessDeniedException.class, () -> historiaClinicaService.listarHistoriaClinicaDePaciente(
                sesionMedico(), new FiltroHistoriaClinica(null, null, null, null, PACIENTE_ID), null));

        verify(consultaRepository, never()).buscarHistoriaDelPaciente(any(), any(), any(), any(), any());
    }

    @Test
    void rechazaPacienteAusenteYRangoInvertido() {
        prepararMedico();
        when(reservaRepository.medicoAtendioOTieneAgendado(MEDICO_ID, PACIENTE_ID, HOY)).thenReturn(true);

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
        when(reservaRepository.medicoAtendioOTieneAgendado(MEDICO_ID, PACIENTE_ID, HOY)).thenReturn(true);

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
        when(reservaRepository.medicoAtendioOTieneAgendado(MEDICO_ID, PACIENTE_ID, HOY)).thenReturn(false);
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
