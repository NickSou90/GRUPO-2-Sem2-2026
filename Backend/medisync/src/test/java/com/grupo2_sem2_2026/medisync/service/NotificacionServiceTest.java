package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.integration.FirebaseMessagingIntegration;
import com.grupo2_sem2_2026.medisync.integration.ResendIntegration;
import com.grupo2_sem2_2026.medisync.model.Consulta;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.Notificacion;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Pase;
import com.grupo2_sem2_2026.medisync.repository.ConsultaRepository;
import com.grupo2_sem2_2026.medisync.repository.NotificacionRepository;
import com.grupo2_sem2_2026.medisync.repository.PaseRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.LocalDate;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class NotificacionServiceTest {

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

    @InjectMocks
    private NotificacionService notificacionService;

    @Test
    void enviarCorreoActivacion_delegaEnResendIntegrationConDatosCorrectos() {
        String email = "lucia.perez@institucion.uy";
        String enlace = "https://medisync.uy/activar?token=xyz123&test=1";

        notificacionService.enviarCorreoActivacion(email, enlace);

        ArgumentCaptor<String> emailCaptor = ArgumentCaptor.forClass(String.class);
        ArgumentCaptor<String> asuntoCaptor = ArgumentCaptor.forClass(String.class);
        ArgumentCaptor<String> htmlCaptor = ArgumentCaptor.forClass(String.class);

        verify(resendIntegration).enviarCorreo(emailCaptor.capture(), asuntoCaptor.capture(), htmlCaptor.capture());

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
        verify(resendIntegration).enviarCorreo(eq("ana@mail.uy"), anyString(), anyString());
        verify(firebaseIntegration).enviarPush(any(), anyString(), anyString());
    }

    @Test
    void notificarConsultaDisponible_reintentaUnaVezYNoFallaSiElCorreoSigueFallando() {
        Consulta consulta = new Consulta();
        consulta.setId(500L);
        when(usuarioRepository.findById(42L)).thenReturn(Optional.of(paciente()));
        when(consultaRepository.findById(500L)).thenReturn(Optional.of(consulta));
        doThrow(new RuntimeException("caído")).when(resendIntegration).enviarCorreo(anyString(), anyString(), anyString());

        notificacionService.notificarConsultaDisponible(42L, 500L);

        verify(resendIntegration, times(2)).enviarCorreo(anyString(), anyString(), anyString());
        verify(notificacionRepository).save(any(Notificacion.class));
        verify(firebaseIntegration).enviarPush(any(), anyString(), anyString());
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

    private static Paciente paciente() {
        Paciente paciente = new Paciente();
        paciente.setId(42L);
        paciente.setCorreo("ana@mail.uy");
        return paciente;
    }
}
