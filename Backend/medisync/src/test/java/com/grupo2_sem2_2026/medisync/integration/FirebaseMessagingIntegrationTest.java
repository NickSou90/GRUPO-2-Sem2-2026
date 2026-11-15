package com.grupo2_sem2_2026.medisync.integration;

import com.google.auth.oauth2.AccessToken;
import com.google.auth.oauth2.GoogleCredentials;
import com.google.firebase.FirebaseApp;
import com.google.firebase.FirebaseOptions;
import com.google.firebase.messaging.FirebaseMessaging;
import com.google.firebase.messaging.FirebaseMessagingException;
import com.google.firebase.messaging.Message;
import com.google.firebase.messaging.MessagingErrorCode;
import com.google.firebase.messaging.Notification;
import com.grupo2_sem2_2026.medisync.dto.DestinatarioDTO;
import com.grupo2_sem2_2026.medisync.exception.FallaServicioPushException;
import com.grupo2_sem2_2026.medisync.exception.TokenFcmInvalidoException;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.mockito.MockedStatic;
import org.mockito.Mockito;

import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertInstanceOf;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

/**
 * Tests de la integración con FCM sin red ni credenciales: modo mock (D7),
 * mapeo de códigos de error (D4/D5) y camino de envío feliz con el singleton
 * de Firebase mockeado (Mockito.mockStatic) y una app de pruebas sin red.
 */
class FirebaseMessagingIntegrationTest {

    private static final String NOMBRE_APP_PRUEBA = "medisync-pruebas";

    /** Libera el registro estático del SDK entre tests (el guard de "medisync" no debe chocar). */
    @AfterEach
    void limpiarAppsDePrueba() {
        FirebaseApp.getApps().stream()
                .filter(app -> app.getName().startsWith(NOMBRE_APP_PRUEBA))
                .forEach(FirebaseApp::delete);
    }

    @Test
    void modoMock_sinCredencialesNoLanzaNiLlamaAFirebase() {
        FirebaseMessagingIntegration integracion = new FirebaseMessagingIntegration("", "");

        assertDoesNotThrow(() -> integracion.enviarPush(
                new DestinatarioDTO("paciente@mail.uy", "tok-12345678", 42L), "Título", "Cuerpo"));
    }

    @Test
    void tokenNuloOBlancoEsUnNoOpAunqueHayaCredenciales() {
        // credenciales presentes (incluso inválidas): el token ausente corta antes de tocar Firebase
        FirebaseMessagingIntegration integracion = new FirebaseMessagingIntegration("{json-inválido}", "");

        assertDoesNotThrow(() -> integracion.enviarPush(
                new DestinatarioDTO("paciente@mail.uy", null, 42L), "Título", "Cuerpo"));
        assertDoesNotThrow(() -> integracion.enviarPush(
                new DestinatarioDTO("paciente@mail.uy", "   ", 42L), "Título", "Cuerpo"));
    }

    @Test
    void credencialesInvalidasNoPropaganLaExcepcionYQuedanEnMock() {
        // JSON que no parsea y ruta inexistente: el push queda apagado, el componente no lanza
        FirebaseMessagingIntegration jsonInvalido = new FirebaseMessagingIntegration("{no-es-json}", "");
        FirebaseMessagingIntegration rutaInexistente = new FirebaseMessagingIntegration("", "/tmp/no/existe/credenciales.json");

        assertDoesNotThrow(() -> jsonInvalido.enviarPush(
                new DestinatarioDTO("paciente@mail.uy", "tok-12345678", 42L), "Título", "Cuerpo"));
        assertDoesNotThrow(() -> rutaInexistente.enviarPush(
                new DestinatarioDTO("paciente@mail.uy", "tok-12345678", 42L), "Título", "Cuerpo"));
    }

    @Test
    void mapeaUnregisteredYInvalidArgumentATokenFcmInvalido() {
        RuntimeException unregistered = FirebaseMessagingIntegration.mapearErrorDeFcm(
                MessagingErrorCode.UNREGISTERED, excepcionCon(MessagingErrorCode.UNREGISTERED));
        RuntimeException invalidArgument = FirebaseMessagingIntegration.mapearErrorDeFcm(
                MessagingErrorCode.INVALID_ARGUMENT, excepcionCon(MessagingErrorCode.INVALID_ARGUMENT));

        assertInstanceOf(TokenFcmInvalidoException.class, unregistered);
        assertInstanceOf(TokenFcmInvalidoException.class, invalidArgument);
    }

    @Test
    void mapeaUnCodigoGenericoAFallaServicioPush() {
        RuntimeException internal = FirebaseMessagingIntegration.mapearErrorDeFcm(
                MessagingErrorCode.INTERNAL, excepcionCon(MessagingErrorCode.INTERNAL));
        RuntimeException authDeTerceros = FirebaseMessagingIntegration.mapearErrorDeFcm(
                MessagingErrorCode.THIRD_PARTY_AUTH_ERROR, excepcionCon(MessagingErrorCode.THIRD_PARTY_AUTH_ERROR));

        assertInstanceOf(FallaServicioPushException.class, internal);
        assertInstanceOf(FallaServicioPushException.class, authDeTerceros);
        // la subclase primero: un TokenFcmInvalido NO es una falla genérica de reintento
        assertEquals(FallaServicioPushException.class, internal.getClass());
    }

    @Test
    void envioFelizConstruyeElMensajeYLoEnviaUnaVez() throws Exception {
        FirebaseApp app = FirebaseApp.initializeApp(FirebaseOptions.builder()
                .setCredentials(GoogleCredentials.create(new AccessToken("token-de-prueba", null)))
                .build(), NOMBRE_APP_PRUEBA);
        FirebaseMessagingIntegration integracion = new FirebaseMessagingIntegration("", "");
        integracion.inyectarApp(app);
        Message capturada;
        try (MockedStatic<FirebaseMessaging> singleton = Mockito.mockStatic(FirebaseMessaging.class)) {
            FirebaseMessaging messaging = mock(FirebaseMessaging.class);
            when(messaging.send(Mockito.any(Message.class))).thenReturn("projects/medisync/messages/1");
            singleton.when(() -> FirebaseMessaging.getInstance(Mockito.any())).thenReturn(messaging);

            integracion.enviarPush(new DestinatarioDTO("paciente@mail.uy", "tok-12345678", 42L), "Título", "Cuerpo");

            ArgumentCaptor<Message> captor = ArgumentCaptor.forClass(Message.class);
            verify(messaging, times(1)).send(captor.capture());
            capturada = captor.getValue();
            singleton.verify(() -> FirebaseMessaging.getInstance(Mockito.any()), times(1));
        }
        assertEquals("tok-12345678", token(capturada));
        assertEquals("Título", titulo(capturada));
        assertEquals("Cuerpo", cuerpo(capturada));
        // D10: data payload mínimo, solo usuarioId
        assertEquals(Map.of("usuarioId", "42"), data(capturada));
    }

    @Test
    void envioRechazadoPorTokenMuertoMapeaATokenFcmInvalido() throws Exception {
        FirebaseApp app = FirebaseApp.initializeApp(FirebaseOptions.builder()
                .setCredentials(GoogleCredentials.create(new AccessToken("token-de-prueba", null)))
                .build(), NOMBRE_APP_PRUEBA + "-rechazo");
        FirebaseMessagingIntegration integracion = new FirebaseMessagingIntegration("", "");
        integracion.inyectarApp(app);
        try (MockedStatic<FirebaseMessaging> singleton = Mockito.mockStatic(FirebaseMessaging.class)) {
            // la excepción se arma ANTES del thenThrow: stubbing anidado dentro de thenThrow → UnfinishedStubbing
            FirebaseMessagingException rechazo = excepcionCon(MessagingErrorCode.UNREGISTERED);
            FirebaseMessaging messaging = mock(FirebaseMessaging.class);
            when(messaging.send(Mockito.any(Message.class))).thenThrow(rechazo);
            singleton.when(() -> FirebaseMessaging.getInstance(Mockito.any())).thenReturn(messaging);

            assertThrows(TokenFcmInvalidoException.class, () -> integracion.enviarPush(
                    new DestinatarioDTO("paciente@mail.uy", "tok-muerto", 42L), "Título", "Cuerpo"));
        }
    }

    /** FirebaseMessagingException es final y su constructor es paquete-privado: se simula con Mockito. */
    private static FirebaseMessagingException excepcionCon(MessagingErrorCode codigo) {
        FirebaseMessagingException excepcion = mock(FirebaseMessagingException.class);
        when(excepcion.getMessagingErrorCode()).thenReturn(codigo);
        return excepcion;
    }

    /**
     * El SDK no expone getters públicos en {@link Message}/{@link Notification};
     * se leen los campos privados por reflection para verificar el mensaje
     * capturado (jar en classpath = unnamed module, accesible desde el test).
     */
    private static Object campo(String nombre, Object instancia) {
        try {
            java.lang.reflect.Field field = instancia.getClass().getDeclaredField(nombre);
            field.setAccessible(true);
            return field.get(instancia);
        } catch (ReflectiveOperationException e) {
            throw new IllegalStateException("No se pudo leer el campo " + nombre + " del SDK de FCM", e);
        }
    }

    private static String token(Message mensaje) {
        return (String) campo("token", mensaje);
    }

    private static String titulo(Message mensaje) {
        Notification notificacion = (Notification) campo("notification", mensaje);
        return (String) campo("title", notificacion);
    }

    private static String cuerpo(Message mensaje) {
        Notification notificacion = (Notification) campo("notification", mensaje);
        return (String) campo("body", notificacion);
    }

    @SuppressWarnings("unchecked")
    private static Map<String, String> data(Message mensaje) {
        return (Map<String, String>) campo("data", mensaje);
    }
}
