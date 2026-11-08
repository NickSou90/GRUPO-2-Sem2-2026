package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.integration.FirebaseMessagingIntegration;
import com.grupo2_sem2_2026.medisync.integration.ResendIntegration;
import com.grupo2_sem2_2026.medisync.model.Consulta;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.EstadoReserva;
import com.grupo2_sem2_2026.medisync.model.Medico;
import com.grupo2_sem2_2026.medisync.model.Notificacion;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Pase;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import com.grupo2_sem2_2026.medisync.repository.ConsultaRepository;
import com.grupo2_sem2_2026.medisync.repository.NotificacionRepository;
import com.grupo2_sem2_2026.medisync.repository.PaseRepository;
import com.grupo2_sem2_2026.medisync.repository.ReservaRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.ZoneId;
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class NotificacionServiceTest {

    private static final ZoneId MONTEVIDEO = ZoneId.of("America/Montevideo");

    @Mock
    private ResendIntegration resendIntegration;

    @Mock
    private FirebaseMessagingIntegration firebaseIntegration;
    @Mock
    private NotificacionRepository notificacionRepository;
    @Mock
    private UsuarioRepository usuarioRepository;
    @Mock
    private ConsultaRepository consultaRepository;
    @Mock
    private PaseRepository paseRepository;
    @Mock
    private ReservaRepository reservaRepository;

    private NotificacionService notificacionService;

    /** Envío externo real sin hilos ni pausa: en un test sin Spring, @Async no aplica. */
    @BeforeEach
    void crearServicio() {
        EnvioNotificacionesExternas envioExterno = new EnvioNotificacionesExternas(resendIntegration, firebaseIntegration);
        envioExterno.setPausaEntreIntentos(Duration.ZERO);
        notificacionService = new NotificacionService(envioExterno, notificacionRepository, usuarioRepository,
                consultaRepository, paseRepository, reservaRepository);
    }

    @Test
    void enviarCorreoActivacion_delegaEnResendIntegrationConDatosCorrectos() {
        String email = "lucia.perez@institucion.uy";
        String enlace = "https://medisync.uy/activar?token=xyz123&test=1";

        notificacionService.enviarCorreoActivacion(email, enlace);

        ArgumentCaptor<String> emailCaptor = ArgumentCaptor.forClass(String.class);
        ArgumentCaptor<String> asuntoCaptor = ArgumentCaptor.forClass(String.class);
        ArgumentCaptor<String> htmlCaptor = ArgumentCaptor.forClass(String.class);

        verify(resendIntegration).enviarCorreo(emailCaptor.capture(), asuntoCaptor.capture(), htmlCaptor.capture(), anyString());

        assertEquals(email, emailCaptor.getValue());
        assertEquals("Activación de cuenta - MediSync", asuntoCaptor.getValue());
        assertTrue(htmlCaptor.getValue().contains("Bienvenido/a a MediSync"));
        assertTrue(htmlCaptor.getValue().contains("token=xyz123&amp;test=1"));
    }

    @Test
    void notificarConsultaDisponible_persisteInterfazYEnviaCorreoYPush() {
        Paciente paciente = paciente();
        Consulta consulta = new Consulta();
        consulta.setId(500L);
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(paciente));
        when(consultaRepository.findById(500L)).thenReturn(Optional.of(consulta));

        notificacionService.notificarConsultaDisponible(42L, 500L);

        ArgumentCaptor<Notificacion> captor = ArgumentCaptor.forClass(Notificacion.class);
        verify(notificacionRepository).save(captor.capture());
        assertEquals(paciente, captor.getValue().getPaciente());
        assertEquals(consulta, captor.getValue().getConsulta());
        verify(resendIntegration).enviarCorreo(eq("ana@mail.uy"), anyString(), anyString(), anyString());
        verify(firebaseIntegration).enviarPush(any(), anyString(), anyString());
    }

    @Test
    void notificarConsultaDisponible_reintentaUnaVezYNoFallaSiElCorreoSigueFallando() {
        Consulta consulta = new Consulta();
        consulta.setId(500L);
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(paciente()));
        when(consultaRepository.findById(500L)).thenReturn(Optional.of(consulta));
        doThrow(new RuntimeException("caído")).when(resendIntegration).enviarCorreo(anyString(), anyString(), anyString(), anyString());

        notificacionService.notificarConsultaDisponible(42L, 500L);

        verify(resendIntegration, times(2)).enviarCorreo(anyString(), anyString(), anyString(), anyString());
        verify(notificacionRepository).save(any(Notificacion.class));
        verify(firebaseIntegration).enviarPush(any(), anyString(), anyString());
    }

    @Test
    void notificarConsultaDisponible_enUnaTransaccionEnviaRecienAlConfirmar() {
        Consulta consulta = new Consulta();
        consulta.setId(500L);
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(paciente()));
        when(consultaRepository.findById(500L)).thenReturn(Optional.of(consulta));
        TransactionSynchronizationManager.initSynchronization();
        try {
            notificacionService.notificarConsultaDisponible(42L, 500L);

            verify(notificacionRepository).save(any(Notificacion.class));
            verifyNoInteractions(resendIntegration, firebaseIntegration);

            TransactionSynchronizationManager.getSynchronizations().forEach(TransactionSynchronization::afterCommit);
        } finally {
            TransactionSynchronizationManager.clearSynchronization();
        }
        verify(resendIntegration).enviarCorreo(eq("ana@mail.uy"), anyString(), anyString(), anyString());
        verify(firebaseIntegration).enviarPush(any(), anyString(), anyString());
    }

    @Test
    void reintentoDeCorreoUsaLaMismaClaveDeIdempotencia() {
        doThrow(new RuntimeException("caído")).when(resendIntegration)
                .enviarCorreo(anyString(), anyString(), anyString(), anyString());

        notificacionService.enviarCorreoRecuperacion("ana@mail.uy", "https://front/restablecer-password?token=t");

        ArgumentCaptor<String> claves = ArgumentCaptor.forClass(String.class);
        verify(resendIntegration, times(2)).enviarCorreo(eq("ana@mail.uy"), anyString(), anyString(), claves.capture());
        assertEquals(claves.getAllValues().get(0), claves.getAllValues().get(1));
    }

    @Test
    void notificarPaseOtorgado_incluyeEspecialidadYVigenciaEnElMensaje() {
        Consulta consulta = new Consulta();
        consulta.setId(500L);
        Especialidad especialidad = new Especialidad();
        especialidad.setNombre("Cardiología");
        Pase pase = new Pase();
        pase.setId(88L);
        pase.setConsulta(consulta);
        pase.setEspecialidad(especialidad);
        pase.setFechaValidez(LocalDate.of(2027, 3, 5));
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(paciente()));
        when(paseRepository.findById(88L)).thenReturn(Optional.of(pase));

        notificacionService.notificarPaseOtorgado(42L, 88L);

        ArgumentCaptor<Notificacion> captor = ArgumentCaptor.forClass(Notificacion.class);
        verify(notificacionRepository).save(captor.capture());
        assertTrue(captor.getValue().getMensaje().contains("Cardiología"));
        assertTrue(captor.getValue().getMensaje().contains("05/03/2027"));
        assertEquals(consulta, captor.getValue().getConsulta());
    }

    @Test
    void buscarReservasParaRecordar_tomaSoloLasConsultasDeLasProximas48Horas() {
        notificacionService.setReloj(Clock.fixed(Instant.parse("2026-11-02T13:00:00Z"), MONTEVIDEO)); // 10:00 local
        when(reservaRepository.buscarSinRecordatorio(LocalDate.of(2026, 11, 2), LocalDate.of(2026, 11, 4)))
                .thenReturn(List.of(
                        reserva(1L, LocalDate.of(2026, 11, 2), LocalTime.of(10, 0), EstadoReserva.RESERVADO), // ahora
                        reserva(2L, LocalDate.of(2026, 11, 2), LocalTime.of(10, 30), EstadoReserva.RESERVADO),
                        reserva(3L, LocalDate.of(2026, 11, 4), LocalTime.of(10, 0), EstadoReserva.EMITIDO),   // 48 hs justas
                        reserva(4L, LocalDate.of(2026, 11, 4), LocalTime.of(10, 30), EstadoReserva.RESERVADO)));

        assertEquals(List.of(2L, 3L), notificacionService.buscarReservasParaRecordar());
    }

    @Test
    void notificarRecordatorio_persisteConLaReservaYEnviaCorreoYPush() {
        ReservaOrden reserva = reserva(7L, LocalDate.of(2026, 11, 4), LocalTime.of(9, 30), EstadoReserva.RESERVADO);
        when(reservaRepository.bloquearReservaParaRecordatorio(7L)).thenReturn(Optional.of(reserva));

        notificacionService.notificarRecordatorio(7L);

        ArgumentCaptor<Notificacion> captor = ArgumentCaptor.forClass(Notificacion.class);
        verify(notificacionRepository).save(captor.capture());
        Notificacion notificacion = captor.getValue();
        assertEquals(reserva, notificacion.getReserva());
        assertNull(notificacion.getConsulta());
        assertEquals("Le recordamos su consulta de Cardiología con Marta Suárez el 04/11/2026 a las 09:30.",
                notificacion.getMensaje());
        verify(resendIntegration).enviarCorreo(eq("ana@mail.uy"), eq("Recordatorio de consulta"), anyString(), anyString());
        verify(firebaseIntegration).enviarPush(any(), eq("Recordatorio de consulta"), anyString());
    }

    @Test
    void notificarRecordatorio_noRepiteNiAvisaReservasCanceladasOInexistentes() {
        when(reservaRepository.bloquearReservaParaRecordatorio(7L)).thenReturn(Optional.of(
                reserva(7L, LocalDate.of(2026, 11, 4), LocalTime.of(9, 30), EstadoReserva.RESERVADO)));
        when(notificacionRepository.existsByReservaId(7L)).thenReturn(true);
        when(reservaRepository.bloquearReservaParaRecordatorio(8L)).thenReturn(Optional.of(
                reserva(8L, LocalDate.of(2026, 11, 4), LocalTime.of(10, 0), EstadoReserva.CANCELADO)));
        when(reservaRepository.bloquearReservaParaRecordatorio(9L)).thenReturn(Optional.empty());

        notificacionService.notificarRecordatorio(7L);
        notificacionService.notificarRecordatorio(8L);
        notificacionService.notificarRecordatorio(9L);

        verify(notificacionRepository, never()).save(any());
        verifyNoInteractions(resendIntegration, firebaseIntegration);
    }

    @Test
    void notificarRecordatorio_siFallaElCorreoReintentaYSigueConElPush() {
        when(reservaRepository.bloquearReservaParaRecordatorio(7L)).thenReturn(Optional.of(
                reserva(7L, LocalDate.of(2026, 11, 4), LocalTime.of(9, 30), EstadoReserva.RESERVADO)));
        doThrow(new RuntimeException("caído")).when(resendIntegration).enviarCorreo(anyString(), anyString(), anyString(), anyString());

        notificacionService.notificarRecordatorio(7L);

        verify(notificacionRepository).save(any());
        verify(resendIntegration, times(2)).enviarCorreo(anyString(), anyString(), anyString(), anyString());
        verify(firebaseIntegration).enviarPush(any(), anyString(), anyString());
    }

    @Test
    void listarNotificaciones_usaElPacienteDeLaSesion() {
        Paciente paciente = paciente();
        paciente.setRegistrado(true);
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(paciente));
        Notificacion notificacion = new Notificacion();
        notificacion.setId(3L);
        notificacion.setMensaje("Le recordamos su consulta");
        PageRequest pagina = PageRequest.of(0, 20);
        when(notificacionRepository.findByPacienteIdOrderByFechaEnvioDescIdDesc(42L, pagina))
                .thenReturn(new PageImpl<>(List.of(notificacion)));

        var resultado = notificacionService.listarNotificaciones(
                new SesionDTO("t", null, "42", "ana@mail.uy", "Ana", Perfil.PACIENTE), pagina);

        assertEquals("Le recordamos su consulta", resultado.getContent().get(0).mensaje());
    }

    @Test
    void listarNotificaciones_rechazaOtroPerfil() {
        assertThrows(AccessDeniedException.class, () -> notificacionService.listarNotificaciones(
                new SesionDTO("t", null, "9", "m@x.uy", "M", Perfil.MEDICO), PageRequest.of(0, 20)));
    }

    private static ReservaOrden reserva(Long id, LocalDate fecha, LocalTime hora, EstadoReserva estado) {
        Medico medico = new Medico();
        medico.setNombre("Marta");
        medico.setApellido("Suárez");
        Especialidad especialidad = new Especialidad();
        especialidad.setNombre("Cardiología");
        TurnoSemanal turno = new TurnoSemanal();
        turno.setMedico(medico);
        turno.setEspecialidad(especialidad);
        ReservaOrden reserva = new ReservaOrden();
        reserva.setId(id);
        reserva.setFecha(fecha);
        reserva.setHora(hora);
        reserva.setEstado(estado);
        reserva.setPaciente(paciente());
        reserva.setTurno(turno);
        return reserva;
    }

    private static Paciente paciente() {
        Paciente paciente = new Paciente();
        paciente.setId(42L);
        paciente.setCorreo("ana@mail.uy");
        return paciente;
    }
}
