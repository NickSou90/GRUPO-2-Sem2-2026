package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.integration.ResendIntegration;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.Mockito.verify;

@ExtendWith(MockitoExtension.class)
class NotificacionServiceTest {

    @Mock
    private ResendIntegration resendIntegration;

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
}

