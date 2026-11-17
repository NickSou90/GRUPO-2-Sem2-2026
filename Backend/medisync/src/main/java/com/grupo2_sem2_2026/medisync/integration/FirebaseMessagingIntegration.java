package com.grupo2_sem2_2026.medisync.integration;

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
import jakarta.annotation.PostConstruct;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.io.ByteArrayInputStream;
import java.io.FileInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;

/**
 * Puente con Firebase Cloud Messaging (Documento de Arquitectura §3.3) para
 * notificaciones push al dispositivo del paciente (RNF-10, canal push),
 * sobre el Firebase Admin SDK.
 *
 * <p><b>Credenciales (D8):</b> el JSON de la service account llega por la
 * variable {@code FIREBASE_CREDENTIALS_JSON} (su CONTENIDO, la prioritaria;
 * pensada para Render) o por {@code FIREBASE_CREDENTIALS_PATH} (ruta de un
 * archivo local). Nunca se hardcodea ni se loguea el JSON.</p>
 *
 * <p><b>Inicialización diferida y protegida (D6):</b> el {@link FirebaseApp}
 * nombrado {@code "medisync"} se crea la primera vez que se necesita un envío
 * (no en el arranque) y bajo guard, de modo que un JSON inválido o una ruta
 * inexistente se registran como ERROR con el push apagado y el componente
 * sigue operativo en modo mock: la excepción JAMÁS se propaga al llamador ni
 * tumba el arranque.</p>
 *
 * <p><b>Modo mock (D7):</b> sin credenciales —igual que {@link ResendIntegration}
 * sin {@code RESEND_API_KEY}— solo registra el envío en el log, así se puede
 * trabajar en local y correr los tests sin credenciales de Firebase.</p>
 */
@Component
public class FirebaseMessagingIntegration {

    private static final Logger log = LoggerFactory.getLogger(FirebaseMessagingIntegration.class);
    private static final String NOMBRE_APP = "medisync";

    private final String credencialesJson;
    private final String credencialesPath;

    /** App inicializada en el primer envío; null = aún sin inicializar o inicialización fallida. */
    private volatile FirebaseApp app;

    /**
     * Sticky a propósito (D6): si el JSON de credenciales es inválido no se
     * reintentan las inicializaciones en cada envío (evita spamear el log);
     * el push queda apagado hasta reiniciar el proceso, que vuelve a intentar.
     */
    private volatile boolean inicializacionFallida;

    public FirebaseMessagingIntegration(
            @Value("${FIREBASE_CREDENTIALS_JSON:}") String credencialesJson,
            @Value("${FIREBASE_CREDENTIALS_PATH:}") String credencialesPath
    ) {
        this.credencialesJson = credencialesJson == null ? "" : credencialesJson.trim();
        this.credencialesPath = credencialesPath == null ? "" : credencialesPath.trim();
    }

    /**
     * D7 — Al arrancar solo avisa si el push queda en modo mock: la
     * inicialización de Firebase es diferida al primer envío (D6), así que
     * acá NO se toca el SDK (y un arranque sin credenciales es un estado
     * válido, no un error).
     */
    @PostConstruct
    void advertirSiElPushQuedaEnMock() {
        if (credencialesJson.isBlank() && credencialesPath.isBlank()) {
            log.warn("Sin FIREBASE_CREDENTIALS_JSON/FIREBASE_CREDENTIALS_PATH: el push opera en modo mock (solo log) hasta configurar las credenciales.");
        }
    }

    /**
     * Soporte RF-16/RF-17/RF-35 — Envía la notificación push al dispositivo
     * del destinatario; envío simple sin reintento (RNF-10: el reintento por
     * canal lo aplica EnvioNotificacionesExternas.enviarConReintento).
     *
     * <p>Si el destinatario no trae token FCM ({@code fcmToken} null/blank,
     * como los destinatarios de correo) es un no-op silencioso en DEBUG: no es
     * un error, es un paciente sin la app registrada (o un envío solo por
     * correo).</p>
     *
     * @throws TokenFcmInvalidoException FCM rechazó el token (UNREGISTERED o
     *                                   malformado): lo da de baja quien llama
     * @throws FallaServicioPushException FCM no respondió o rechazó el envío por otra causa
     */
    public void enviarPush(DestinatarioDTO destino, String titulo, String mensaje) {
        if (destino.fcmToken() == null || destino.fcmToken().isBlank()) {
            log.debug("Push al usuario {} sin token FCM: no se envía (destinatario sin app registrada).", destino.usuarioId());
            return;
        }
        FirebaseApp appActiva = appActiva();
        if (appActiva == null) {
            log.info("[MOCK FCM] Enviando push al usuario {} con título: '{}'", destino.usuarioId(), titulo);
            return;
        }

        // Data payload mínimo (D10): solo usuarioId; el enrutamiento lo define la app móvil.
        // @SuppressWarnings: setToken aparece @Deprecated en firebase-admin 9.12.0 sugiriendo
        // setFid(), pero ese método setea el campo FID (Firebase Installation ID), que es otra
        // cosa: setToken sigue siendo la ÚNICA API del SDK para enviar al token de registro
        // del dispositivo (el code snippet del brief lo usa).
        @SuppressWarnings("deprecation")
        Message notificacion = Message.builder()
                .setToken(destino.fcmToken())
                .setNotification(Notification.builder()
                        .setTitle(titulo)
                        .setBody(mensaje)
                        .build())
                .putData("usuarioId", String.valueOf(destino.usuarioId()))
                .build();
        try {
            FirebaseMessaging.getInstance(appActiva).send(notificacion);
        } catch (FirebaseMessagingException rechazo) {
            throw mapearErrorDeFcm(rechazo.getMessagingErrorCode(), rechazo);
        }
    }

    /**
     * Inicialización diferida y protegida (D6): la primera vez que se necesita
     * un envío, y solo una vez; un fallo de credenciales deja el push apagado
     * (modo mock) sin propagar nada. Si Firebase ya tiene la app nombrada
     * {@code "medisync"} (p. ej. inicializada en otro lugar de esta JVM), la
     * reutiliza en vez de chocar con el guard del SDK.
     */
    private FirebaseApp appActiva() {
        FirebaseApp appLocal = app;
        if (appLocal != null) {
            return appLocal;
        }
        synchronized (this) {
            if (app != null) {
                return app;
            }
            if (inicializacionFallida) {
                return null; // el push ya quedó apagado por credenciales inválidas
            }
            if (credencialesJson.isBlank() && credencialesPath.isBlank()) {
                return null; // sin credenciales: modo mock (D7)
            }
            try {
                app = inicializarApp();
            } catch (IOException | IllegalArgumentException credencialesInvalidas) {
                inicializacionFallida = true;
                log.error("Credenciales de Firebase inválidas o inaccesibles: el push queda apagado y la integración sigue en modo mock. Causa: {}",
                        credencialesInvalidas.getMessage());
                return null;
            }
            log.info("Firebase Cloud Messaging inicializado (app '{}'): el push está activo.", NOMBRE_APP);
            return app;
        }
    }

    private FirebaseApp inicializarApp() throws IOException {
        // Prioritaria FIREBASE_CREDENTIALS_JSON (contenido del JSON, D8); si no, el archivo local.
        InputStream origen = credencialesJson.isBlank()
                ? new FileInputStream(credencialesPath)
                : new ByteArrayInputStream(credencialesJson.getBytes(StandardCharsets.UTF_8));
        GoogleCredentials credenciales = GoogleCredentials.fromStream(origen);
        FirebaseOptions opciones = FirebaseOptions.builder().setCredentials(credenciales).build();
        boolean yaInicializada = FirebaseApp.getApps().stream()
                .anyMatch(existente -> NOMBRE_APP.equals(existente.getName()));
        return yaInicializada ? FirebaseApp.getInstance(NOMBRE_APP) : FirebaseApp.initializeApp(opciones, NOMBRE_APP);
    }

    /**
     * Mapeo del código de error de FCM a la excepción del dominio (D5/D4),
     * estático y paquete-privado para poder testearlo sin el singleton de
     * Firebase: token muerto o malformado → {@link TokenFcmInvalidoException}
     * (se da de baja y NO se reintentan); cualquier otra causa →
     * {@link FallaServicioPushException} (SÍ entra al reintento de RNF-10).
     */
    static RuntimeException mapearErrorDeFcm(MessagingErrorCode codigo, FirebaseMessagingException causa) {
        if (codigo == MessagingErrorCode.UNREGISTERED || codigo == MessagingErrorCode.INVALID_ARGUMENT) {
            return new TokenFcmInvalidoException(
                    "El token FCM del dispositivo ya no sirve (código " + codigo + "): " + causa.getMessage());
        }
        return new FallaServicioPushException(
                "FCM rechazó el envío del push (código " + codigo + "): " + causa.getMessage());
    }

    /** Inyecta una app ya inicializada; reemplazable solo desde los tests (patrón setReloj/setPausaEntreIntentos). */
    void inyectarApp(FirebaseApp appParaPruebas) {
        this.app = appParaPruebas;
    }
}
