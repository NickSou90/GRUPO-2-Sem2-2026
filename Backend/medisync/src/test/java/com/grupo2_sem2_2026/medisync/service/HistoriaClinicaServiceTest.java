package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.AntecedentesPacienteDTO;
import com.grupo2_sem2_2026.medisync.dto.CambiosAntecedentesRequest;
import com.grupo2_sem2_2026.medisync.dto.ConsultaDTO;
import com.grupo2_sem2_2026.medisync.dto.PaseSolicitadoRequest;
import com.grupo2_sem2_2026.medisync.dto.RegistrarConsultaRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.ConsultaYaRealizadaException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.PacienteInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.ReservaInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.ReservaNoPermitidaException;
import com.grupo2_sem2_2026.medisync.model.AntecedentePaciente;
import com.grupo2_sem2_2026.medisync.model.Consulta;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.EstadoReserva;
import com.grupo2_sem2_2026.medisync.model.Medico;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.model.TipoAntecedente;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import com.grupo2_sem2_2026.medisync.repository.AntecedentePacienteRepository;
import com.grupo2_sem2_2026.medisync.repository.ConsultaRepository;
import com.grupo2_sem2_2026.medisync.repository.ReservaRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.access.AccessDeniedException;

import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class HistoriaClinicaServiceTest {

    private static final LocalDate HOY = LocalDate.now(ZoneId.of("America/Montevideo"));

    @Mock
    private UsuarioRepository usuarioRepository;
    @Mock
    private ReservaRepository reservaRepository;
    @Mock
    private ConsultaRepository consultaRepository;
    @Mock
    private NotificacionService notificacionService;
    @Mock
    private OtorgadorDePases otorgadorDePases;
    @Mock
    private AntecedentePacienteRepository antecedenteRepository;

    @InjectMocks
    private HistoriaClinicaService service;

    @Test
    void alRegistrarAplicaLosCambiosDeEnfermedadesYAlergias() {
        prepararEscenarioValido(reserva(EstadoReserva.EMITIDO, HOY));
        when(consultaRepository.existsByReservaId(70L)).thenReturn(false);
        when(consultaRepository.save(any(Consulta.class))).thenAnswer(inv -> inv.getArgument(0));
        AntecedentePaciente asma = antecedente(TipoAntecedente.ENFERMEDAD, "Asma");
        AntecedentePaciente diabetes = antecedente(TipoAntecedente.ENFERMEDAD, "Diabetes");
        AntecedentePaciente polen = antecedente(TipoAntecedente.ALERGIA, "Polen");
        when(antecedenteRepository.findByPacienteId(42L)).thenReturn(List.of(asma, diabetes, polen));

        service.registrarConsulta(sesionMedico(), new RegistrarConsultaRequest(
                "12345678", 70L, "Dolor", "D", "T", "S", null, null,
                // «asma» ya está (sin distinguir mayúsculas): no se repite
                new CambiosAntecedentesRequest(List.of(" Hipertensión ", "asma"), List.of("DIABETES")),
                new CambiosAntecedentesRequest(List.of("Penicilina"), List.of("Inexistente"))));

        verify(antecedenteRepository).deleteAll(List.of(diabetes));
        verify(antecedenteRepository).deleteAll(List.of());
        @SuppressWarnings("unchecked")
        ArgumentCaptor<List<AntecedentePaciente>> nuevos = ArgumentCaptor.forClass(List.class);
        verify(antecedenteRepository, times(2)).saveAll(nuevos.capture());
        assertEquals(List.of("Hipertensión"),
                nuevos.getAllValues().get(0).stream().map(AntecedentePaciente::getNombre).toList());
        assertEquals(TipoAntecedente.ENFERMEDAD, nuevos.getAllValues().get(0).get(0).getTipo());
        assertEquals(42L, nuevos.getAllValues().get(0).get(0).getPaciente().getId());
        assertEquals(List.of("Penicilina"),
                nuevos.getAllValues().get(1).stream().map(AntecedentePaciente::getNombre).toList());
        assertEquals(TipoAntecedente.ALERGIA, nuevos.getAllValues().get(1).get(0).getTipo());
    }

    @Test
    void sinCambiosNoTocaLasEnfermedadesNiAlergias() {
        prepararEscenarioValido(reserva(EstadoReserva.EMITIDO, HOY));
        when(consultaRepository.existsByReservaId(70L)).thenReturn(false);
        when(consultaRepository.save(any(Consulta.class))).thenAnswer(inv -> inv.getArgument(0));

        service.registrarConsulta(sesionMedico(), new RegistrarConsultaRequest(
                "12345678", 70L, "Dolor", "D", "T", "S", null, null,
                new CambiosAntecedentesRequest(List.of(), null), null));

        verifyNoInteractions(antecedenteRepository);
    }

    @Test
    void siLaConsultaNoSeRegistraNoCambianLasEnfermedadesNiAlergias() {
        prepararEscenarioValido(reserva(EstadoReserva.EMITIDO, HOY));
        when(consultaRepository.existsByReservaId(70L)).thenReturn(true);

        assertThrows(ConsultaYaRealizadaException.class, () -> service.registrarConsulta(sesionMedico(),
                new RegistrarConsultaRequest("12345678", 70L, "Dolor", "D", "T", "S", null, null,
                        new CambiosAntecedentesRequest(List.of("Asma"), null), null)));

        verifyNoInteractions(antecedenteRepository);
    }

    @Test
    void rechazaNombresDeEnfermedadVaciosOLargos() {
        when(usuarioRepository.findById(9L)).thenReturn(Optional.of(medico()));

        assertThrows(DatosInvalidosException.class, () -> service.registrarConsulta(sesionMedico(),
                new RegistrarConsultaRequest("12345678", 70L, "m", "d", "t", "i", null, null,
                        new CambiosAntecedentesRequest(List.of("  "), null), null)));
        assertThrows(DatosInvalidosException.class, () -> service.registrarConsulta(sesionMedico(),
                new RegistrarConsultaRequest("12345678", 70L, "m", "d", "t", "i", null, null,
                        null, new CambiosAntecedentesRequest(null, List.of("x".repeat(201))))));
        verify(consultaRepository, never()).save(any());
        verifyNoInteractions(antecedenteRepository);
    }

    @Test
    void elMedicoVeLasEnfermedadesYAlergiasDeSuPacienteOrdenadas() {
        when(usuarioRepository.findById(9L)).thenReturn(Optional.of(medico()));
        when(reservaRepository.pacienteReservoConMedico(9L, 42L)).thenReturn(true);
        when(antecedenteRepository.findByPacienteId(42L)).thenReturn(List.of(
                antecedente(TipoAntecedente.ENFERMEDAD, "diabetes"),
                antecedente(TipoAntecedente.ALERGIA, "Polen"),
                antecedente(TipoAntecedente.ENFERMEDAD, "Asma")));

        AntecedentesPacienteDTO dto = service.obtenerAntecedentes(sesionMedico(), 42L);

        assertEquals(List.of("Asma", "diabetes"), dto.enfermedades());
        assertEquals(List.of("Polen"), dto.alergias());
    }

    @Test
    void noVeLasEnfermedadesDeUnPacienteAjeno() {
        when(usuarioRepository.findById(9L)).thenReturn(Optional.of(medico()));
        when(reservaRepository.pacienteReservoConMedico(9L, 42L)).thenReturn(false);

        assertThrows(AccessDeniedException.class, () -> service.obtenerAntecedentes(sesionMedico(), 42L));
        verifyNoInteractions(antecedenteRepository);
    }

    private static AntecedentePaciente antecedente(TipoAntecedente tipo, String nombre) {
        AntecedentePaciente antecedente = new AntecedentePaciente();
        antecedente.setTipo(tipo);
        antecedente.setNombre(nombre);
        return antecedente;
    }

    @Test
    void conPasesBloqueaAlPacienteYLosOtorgaAncladosALaConsulta() {
        when(usuarioRepository.findById(9L)).thenReturn(Optional.of(medico()));
        when(usuarioRepository.bloquearPacientePorCi("12345678")).thenReturn(Optional.of(paciente()));
        when(reservaRepository.bloquearReservaParaConsulta(70L))
                .thenReturn(Optional.of(reserva(EstadoReserva.EMITIDO, HOY)));
        when(consultaRepository.existsByReservaId(70L)).thenReturn(false);
        when(consultaRepository.save(any(Consulta.class))).thenAnswer(inv -> {
            Consulta consulta = inv.getArgument(0);
            consulta.setId(500L);
            return consulta;
        });
        List<PaseSolicitadoRequest> pases = List.of(new PaseSolicitadoRequest(4L, 1));

        service.registrarConsulta(sesionMedico(), new RegistrarConsultaRequest(
                "12345678", 70L, "Dolor", "D", "T", "S", null, pases));

        ArgumentCaptor<Consulta> consulta = ArgumentCaptor.forClass(Consulta.class);
        verify(otorgadorDePases).otorgar(consulta.capture(), any(Paciente.class), eq(pases), eq(HOY));
        assertEquals(500L, consulta.getValue().getId());
        verify(usuarioRepository, never()).buscarPacientePorCi(any());
    }

    @Test
    void sinPasesNoOtorgaNinguno() {
        prepararEscenarioValido(reserva(EstadoReserva.EMITIDO, HOY));
        when(consultaRepository.existsByReservaId(70L)).thenReturn(false);
        when(consultaRepository.save(any(Consulta.class))).thenAnswer(inv -> inv.getArgument(0));

        service.registrarConsulta(sesionMedico(), new RegistrarConsultaRequest(
                "12345678", 70L, "Dolor", "D", "T", "S", null, List.of()));

        verifyNoInteractions(otorgadorDePases);
    }

    @Test
    void registraConsultaYNotificaAlPaciente() {
        prepararEscenarioValido(reserva(EstadoReserva.EMITIDO, HOY));
        when(consultaRepository.existsByReservaId(70L)).thenReturn(false);
        when(consultaRepository.save(any(Consulta.class))).thenAnswer(inv -> {
            Consulta consulta = inv.getArgument(0);
            consulta.setId(500L);
            return consulta;
        });

        ConsultaDTO dto = service.registrarConsulta(sesionMedico(), request("12345678", 70L, "  Dolor  "));

        ArgumentCaptor<Consulta> captor = ArgumentCaptor.forClass(Consulta.class);
        verify(consultaRepository).save(captor.capture());
        assertEquals("Dolor", captor.getValue().getMotivo());
        assertNull(captor.getValue().getOtrosDatos());
        assertEquals(500L, dto.id());
        assertEquals(42L, dto.pacienteId());
        assertEquals(9L, dto.medicoId());
        assertEquals(3L, dto.especialidadId());
        assertEquals(HOY, dto.fecha());
        assertTrue(dto.realizada());
        verify(notificacionService).notificarConsultaDisponible(42L, 500L);
    }

    @Test
    void pacienteInexistenteNoGuardaNada() {
        when(usuarioRepository.findById(9L)).thenReturn(Optional.of(medico()));
        when(usuarioRepository.buscarPacientePorCi("99999999")).thenReturn(Optional.empty());

        assertThrows(PacienteInexistenteException.class,
                () -> service.registrarConsulta(sesionMedico(), request("99999999", 70L, "Dolor")));

        verify(consultaRepository, never()).save(any());
    }

    @Test
    void rechazaReservaDeOtroMedico() {
        ReservaOrden reserva = reserva(EstadoReserva.EMITIDO, HOY);
        reserva.getTurno().getMedico().setId(77L);
        prepararEscenarioValido(reserva);

        assertThrows(AccesoNoAutorizadoException.class,
                () -> service.registrarConsulta(sesionMedico(), request("12345678", 70L, "Dolor")));

        verify(consultaRepository, never()).save(any());
    }

    @Test
    void rechazaReservaDeOtroPaciente() {
        ReservaOrden reserva = reserva(EstadoReserva.EMITIDO, HOY);
        reserva.getPaciente().setId(43L);
        prepararEscenarioValido(reserva);

        assertThrows(DatosInvalidosException.class,
                () -> service.registrarConsulta(sesionMedico(), request("12345678", 70L, "Dolor")));
    }

    @Test
    void rechazaReservaSinOrdenEmitidaOFutura() {
        prepararEscenarioValido(reserva(EstadoReserva.RESERVADO, HOY));
        assertThrows(ReservaNoPermitidaException.class,
                () -> service.registrarConsulta(sesionMedico(), request("12345678", 70L, "Dolor")));

        when(reservaRepository.bloquearReservaParaConsulta(71L))
                .thenReturn(Optional.of(reserva(EstadoReserva.EMITIDO, HOY.plusDays(1))));
        assertThrows(ReservaNoPermitidaException.class,
                () -> service.registrarConsulta(sesionMedico(), request("12345678", 71L, "Dolor")));
        verify(consultaRepository, never()).save(any());
    }

    @Test
    void soloSeRegistraLaConsultaElMismoDiaDeLaReserva() {
        when(usuarioRepository.findById(9L)).thenReturn(Optional.of(medico()));
        when(usuarioRepository.buscarPacientePorCi("12345678")).thenReturn(Optional.of(paciente()));
        when(reservaRepository.bloquearReservaParaConsulta(70L))
                .thenReturn(Optional.of(reserva(EstadoReserva.EMITIDO, HOY.minusDays(1))));

        ReservaNoPermitidaException error = assertThrows(ReservaNoPermitidaException.class,
                () -> service.registrarConsulta(sesionMedico(), request("12345678", 70L, "Dolor")));

        assertEquals("La consulta solo se puede registrar el mismo día de la reserva.", error.getMessage());
        verify(consultaRepository, never()).save(any());
    }

    @Test
    void rechazaReservaInexistente() {
        when(usuarioRepository.findById(9L)).thenReturn(Optional.of(medico()));
        when(usuarioRepository.buscarPacientePorCi("12345678")).thenReturn(Optional.of(paciente()));
        when(reservaRepository.bloquearReservaParaConsulta(70L)).thenReturn(Optional.empty());

        assertThrows(ReservaInexistenteException.class,
                () -> service.registrarConsulta(sesionMedico(), request("12345678", 70L, "Dolor")));
    }

    @Test
    void rechazaConsultaDuplicadaParaLaMismaReserva() {
        prepararEscenarioValido(reserva(EstadoReserva.EMITIDO, HOY));
        when(consultaRepository.existsByReservaId(70L)).thenReturn(true);

        assertThrows(ConsultaYaRealizadaException.class,
                () -> service.registrarConsulta(sesionMedico(), request("12345678", 70L, "Dolor")));

        verify(consultaRepository, never()).save(any());
    }

    @Test
    void rechazaDatosIncompletos() {
        when(usuarioRepository.findById(9L)).thenReturn(Optional.of(medico()));

        assertThrows(DatosInvalidosException.class,
                () -> service.registrarConsulta(sesionMedico(), request("12345678", 70L, " ")));
        assertThrows(DatosInvalidosException.class,
                () -> service.registrarConsulta(sesionMedico(), request("12345678", null, "Dolor")));
        assertThrows(DatosInvalidosException.class, () -> service.registrarConsulta(sesionMedico(), null));
    }


    @Test
    void rechazaTextosQueSuperanElLargoMaximo() {
        when(usuarioRepository.findById(9L)).thenReturn(Optional.of(medico()));
        String largo = "x".repeat(5001);

        assertThrows(DatosInvalidosException.class, () -> service.registrarConsulta(sesionMedico(),
                new RegistrarConsultaRequest("12345678", 70L, "m", largo, "t", "i", null)));
        assertThrows(DatosInvalidosException.class, () -> service.registrarConsulta(sesionMedico(),
                new RegistrarConsultaRequest("12345678", 70L, "m", "d", "t", "i", largo)));
    }
    @Test
    void soloUnMedicoAutenticadoPuedeRegistrar() {
        SesionDTO paciente = new SesionDTO("t", "r", "42", "p@x.uy", "P", Perfil.PACIENTE);

        assertThrows(AccesoNoAutorizadoException.class,
                () -> service.registrarConsulta(paciente, request("12345678", 70L, "Dolor")));
        assertThrows(AccesoNoAutorizadoException.class,
                () -> service.registrarConsulta(null, request("12345678", 70L, "Dolor")));
    }

    private void prepararEscenarioValido(ReservaOrden reserva) {
        when(usuarioRepository.findById(9L)).thenReturn(Optional.of(medico()));
        when(usuarioRepository.buscarPacientePorCi("12345678")).thenReturn(Optional.of(paciente()));
        when(reservaRepository.bloquearReservaParaConsulta(70L)).thenReturn(Optional.of(reserva));
    }

    private static RegistrarConsultaRequest request(String ci, Long idReserva, String motivo) {
        return new RegistrarConsultaRequest(ci, idReserva, motivo, "Diagnóstico", "Tratamiento", "Seguimiento", " ");
    }

    private static SesionDTO sesionMedico() {
        return new SesionDTO("t", "r", "9", "m@institucion.uy", "Médico", Perfil.MEDICO);
    }

    private static Medico medico() {
        Medico medico = new Medico();
        medico.setId(9L);
        medico.setActivo(true);
        return medico;
    }

    private static Paciente paciente() {
        Paciente paciente = new Paciente();
        paciente.setId(42L);
        paciente.setActivo(true);
        return paciente;
    }

    private static ReservaOrden reserva(EstadoReserva estado, LocalDate fecha) {
        Especialidad especialidad = new Especialidad();
        especialidad.setId(3L);
        TurnoSemanal turno = new TurnoSemanal();
        turno.setMedico(medico());
        turno.setEspecialidad(especialidad);
        ReservaOrden reserva = new ReservaOrden();
        reserva.setId(70L);
        reserva.setFecha(fecha);
        reserva.setEstado(estado);
        reserva.setPaciente(paciente());
        reserva.setTurno(turno);
        return reserva;
    }
}
