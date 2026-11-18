package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.ContactoRequest;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.DemasiadosMensajesException;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneId;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;

/** Formulario público «Contacto»: validación, los dos correos y el límite de mensajes. */
class ContactoServiceTest {

    private static final String CENTRO = "centro@medisync.uy";
    private static final ZoneId MONTEVIDEO = ZoneId.of("America/Montevideo");
    private static final Instant AHORA = Instant.parse("2026-11-16T18:30:00Z"); // 15:30 en Montevideo

    private EnvioNotificacionesExternas envio;
    private ContactoService servicio;

    @BeforeEach
    void preparar() {
        envio = mock(EnvioNotificacionesExternas.class);
        servicio = new ContactoService(envio, CENTRO);
        servicio.setReloj(Clock.fixed(AHORA, MONTEVIDEO));
    }

    @Test
    void mandaElMensajeAlCentroConResponderAYUnaConfirmacionAQuienEscribio() {
        servicio.enviarMensaje(new ContactoRequest("  Ana Pérez ", " ana@mail.uy ", "Hola,\nquisiera saber <algo>"));

        ArgumentCaptor<String> cuerpoCentro = ArgumentCaptor.forClass(String.class);
        verify(envio).enviarCorreo(eq(CENTRO), eq("Nuevo mensaje de contacto de Ana Pérez - MediSync"),
                cuerpoCentro.capture(), eq("ana@mail.uy"));
        assertThat(cuerpoCentro.getValue())
                .contains("Ana Pérez", "ana@mail.uy", "16/11/2026 15:30")
                .contains("Hola,<br>quisiera saber &lt;algo&gt;")
                .doesNotContain("<algo>");

        verify(envio).enviarCorreo("ana@mail.uy", "Recibimos su mensaje - MediSync",
                ContactoService.CONFIRMACION_HTML);
    }

    @Test
    void laConfirmacionNoRepiteNadaDeLoQueEscribioLaPersona() {
        // La dirección no se verifica: si la confirmación repitiera el texto, cualquiera
        // podría mandarle un mensaje propio a un tercero desde el dominio de MediSync.
        servicio.enviarMensaje(new ContactoRequest("Banco Falso", "victima@mail.uy",
                "Su cuenta fue suspendida, ingrese a http://sitio-falso.test"));

        ArgumentCaptor<String> cuerpo = ArgumentCaptor.forClass(String.class);
        verify(envio).enviarCorreo(eq("victima@mail.uy"), anyString(), cuerpo.capture());
        assertThat(cuerpo.getValue()).doesNotContain("Banco Falso", "suspendida", "sitio-falso");
    }

    @Test
    void elNombreVaEnUnaSolaLineaEnElAsunto() {
        servicio.enviarMensaje(new ContactoRequest("Ana\r\nBcc: otro", "ana@mail.uy", "Hola"));

        verify(envio).enviarCorreo(eq(CENTRO), eq("Nuevo mensaje de contacto de Ana Bcc: otro - MediSync"),
                anyString(), eq("ana@mail.uy"));
    }

    @Test
    void rechazaCamposVaciosCorreoInvalidoYTextosDemasiadoLargos() {
        assertThatThrownBy(() -> servicio.enviarMensaje(null))
                .isInstanceOf(DatosInvalidosException.class).hasMessage("Ingrese su nombre.");
        assertThatThrownBy(() -> servicio.enviarMensaje(new ContactoRequest("Ana", " ", "Hola")))
                .isInstanceOf(DatosInvalidosException.class).hasMessage("Ingrese su correo electrónico.");
        assertThatThrownBy(() -> servicio.enviarMensaje(new ContactoRequest("Ana", "ana@mail.uy", "")))
                .isInstanceOf(DatosInvalidosException.class).hasMessage("Escriba su comentario o mensaje.");
        assertThatThrownBy(() -> servicio.enviarMensaje(new ContactoRequest("Ana", "ana@example.com", "Hola")))
                .isInstanceOf(DatosInvalidosException.class).hasMessage("Ingrese un correo electrónico válido.");
        assertThatThrownBy(() -> servicio.enviarMensaje(new ContactoRequest(
                "A".repeat(ContactoService.LARGO_MAXIMO_NOMBRE + 1), "ana@mail.uy", "Hola")))
                .isInstanceOf(DatosInvalidosException.class);
        assertThatThrownBy(() -> servicio.enviarMensaje(new ContactoRequest(
                "Ana", "ana@mail.uy", "x".repeat(ContactoService.LARGO_MAXIMO_MENSAJE + 1))))
                .isInstanceOf(DatosInvalidosException.class);

        verifyNoInteractions(envio);
    }

    @Test
    void limitaLosMensajesPorCorreoDentroDeLaVentana() {
        for (int i = 0; i < ContactoService.MENSAJES_POR_CORREO; i++) {
            servicio.enviarMensaje(new ContactoRequest("Ana", "ana@mail.uy", "Hola " + i));
        }

        assertThatThrownBy(() -> servicio.enviarMensaje(new ContactoRequest("Ana", "ANA@mail.uy", "Otro")))
                .isInstanceOf(DemasiadosMensajesException.class);
        verify(envio, never()).enviarCorreo(eq("ANA@mail.uy"), anyString(), anyString());

        // otro correo sí puede escribir, y pasada la ventana el primero también
        servicio.enviarMensaje(new ContactoRequest("Beto", "beto@mail.uy", "Hola"));
        servicio.setReloj(Clock.fixed(AHORA.plus(ContactoService.VENTANA).plusSeconds(1), MONTEVIDEO));
        servicio.enviarMensaje(new ContactoRequest("Ana", "ana@mail.uy", "De nuevo"));
    }

    @Test
    void limitaLosMensajesEnTotal() {
        for (int i = 0; i < ContactoService.MENSAJES_EN_TOTAL; i++) {
            servicio.enviarMensaje(new ContactoRequest("Persona", "p" + i + "@mail.uy", "Hola"));
        }

        assertThatThrownBy(() -> servicio.enviarMensaje(new ContactoRequest("Otra", "otra@mail.uy", "Hola")))
                .isInstanceOf(DemasiadosMensajesException.class)
                .hasMessage("Se enviaron demasiados mensajes. Inténtelo de nuevo más tarde.");
    }

    @Test
    void limitaLosMensajesDelDiaAunqueSeRespeteElLimitePorHora() {
        // Tandas por debajo del límite por hora, separadas por más de una hora
        int enviados = 0;
        Instant momento = AHORA;
        while (enviados < ContactoService.MENSAJES_POR_DIA) {
            servicio.setReloj(Clock.fixed(momento, MONTEVIDEO));
            for (int i = 0; i < ContactoService.MENSAJES_EN_TOTAL && enviados < ContactoService.MENSAJES_POR_DIA; i++) {
                servicio.enviarMensaje(new ContactoRequest("Persona", "p" + enviados + "@mail.uy", "Hola"));
                enviados++;
            }
            momento = momento.plus(ContactoService.VENTANA).plusSeconds(1);
        }

        servicio.setReloj(Clock.fixed(momento, MONTEVIDEO));
        assertThatThrownBy(() -> servicio.enviarMensaje(new ContactoRequest("Otra", "otra@mail.uy", "Hola")))
                .isInstanceOf(DemasiadosMensajesException.class);

        // pasadas 24 h desde los primeros envíos, se puede volver a escribir
        servicio.setReloj(Clock.fixed(AHORA.plus(ContactoService.VENTANA_DIARIA).plusSeconds(1), MONTEVIDEO));
        servicio.enviarMensaje(new ContactoRequest("Otra", "otra@mail.uy", "Hola"));
    }
}
