package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.ContactoRequest;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.DemasiadosMensajesException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.ArrayDeque;
import java.util.Deque;
import java.util.HashMap;
import java.util.Locale;
import java.util.Map;

/**
 * Formulario público «Contacto»: el mensaje llega por correo a la casilla del
 * centro (con «Responder a» = quien escribió) y a quien escribió le llega una
 * copia como constancia de que se envió.
 *
 * <p>Es una ruta sin sesión que manda correos reales desde el dominio de
 * MediSync, así que se limita la cantidad de mensajes por correo y en total
 * dentro de una ventana de tiempo. El límite vive en memoria: alcanza para una
 * sola instancia del backend (Render) y se reinicia con el servidor.</p>
 */
@Service
public class ContactoService {

    static final int LARGO_MAXIMO_NOMBRE = 100;
    static final int LARGO_MAXIMO_CORREO = 254;
    static final int LARGO_MAXIMO_MENSAJE = 2000;
    static final int MENSAJES_POR_CORREO = 3;
    static final int MENSAJES_EN_TOTAL = 30;
    static final Duration VENTANA = Duration.ofHours(1);

    private static final ZoneId ZONA_MONTEVIDEO = ZoneId.of("America/Montevideo");
    private static final DateTimeFormatter FORMATO_FECHA = DateTimeFormatter.ofPattern("dd/MM/yyyy HH:mm");

    private final EnvioNotificacionesExternas envioExterno;
    private final String correoCentro;

    /** Momentos de los últimos envíos: por correo (en minúsculas) y en total. */
    private final Map<String, Deque<Instant>> enviosPorCorreo = new HashMap<>();
    private final Deque<Instant> enviosTotales = new ArrayDeque<>();

    /** Reloj de "ahora"; reemplazable solo desde los tests. */
    private Clock reloj = Clock.system(ZONA_MONTEVIDEO);

    public ContactoService(
            EnvioNotificacionesExternas envioExterno,
            @Value("${medisync.contacto.destino:proyectomedisync@gmail.com}") String correoCentro
    ) {
        this.envioExterno = envioExterno;
        this.correoCentro = correoCentro;
    }

    void setReloj(Clock reloj) {
        this.reloj = reloj;
    }

    /**
     * Valida el mensaje y manda los dos correos (en un hilo secundario, con
     * reintento: ver {@link EnvioNotificacionesExternas}).
     *
     * @throws DatosInvalidosException      falta un campo, el correo no es válido o un texto es demasiado largo
     * @throws DemasiadosMensajesException  se superó el límite de mensajes de la última hora
     */
    public void enviarMensaje(ContactoRequest request) {
        String nombre = enUnaLinea(requerido(request == null ? null : request.nombre(), "Ingrese su nombre."));
        String correo = requerido(request == null ? null : request.email(), "Ingrese su correo electrónico.");
        String mensaje = requerido(request == null ? null : request.mensaje(), "Escriba su comentario o mensaje.");

        if (correo.length() > LARGO_MAXIMO_CORREO || !ValidacionCorreo.esValido(correo)) {
            throw new DatosInvalidosException("Ingrese un correo electrónico válido.");
        }
        if (nombre.length() > LARGO_MAXIMO_NOMBRE) {
            throw new DatosInvalidosException(
                    "El nombre puede tener hasta " + LARGO_MAXIMO_NOMBRE + " caracteres.");
        }
        if (mensaje.length() > LARGO_MAXIMO_MENSAJE) {
            throw new DatosInvalidosException(
                    "El mensaje puede tener hasta " + LARGO_MAXIMO_MENSAJE + " caracteres.");
        }

        registrarEnvio(correo.toLowerCase(Locale.ROOT));

        String fecha = LocalDateTime.now(reloj.withZone(ZONA_MONTEVIDEO)).format(FORMATO_FECHA);
        String datosHtml = "<p><strong>Nombre:</strong> " + escaparHtml(nombre) + "<br>"
                + "<strong>Correo:</strong> " + escaparHtml(correo) + "<br>"
                + "<strong>Fecha:</strong> " + fecha + "</p>"
                + "<p><strong>Mensaje:</strong></p>"
                + "<p>" + escaparHtml(mensaje).replace("\r\n", "\n").replace("\n", "<br>") + "</p>";

        envioExterno.enviarCorreo(correoCentro,
                "Nuevo mensaje de contacto de " + nombre + " - MediSync",
                "<p>Se recibió un mensaje desde el formulario de contacto de MediSync.</p>" + datosHtml
                        + "<p>Para responder, contesta este correo: la respuesta le llega a quien escribió.</p>",
                correo);

        envioExterno.enviarCorreo(correo,
                "Recibimos tu mensaje - MediSync",
                "<p>Hola " + escaparHtml(nombre) + ":</p>"
                        + "<p>Recibimos tu mensaje y te responderemos a la brevedad. "
                        + "Esta es una copia de lo que nos enviaste:</p>" + datosHtml
                        + "<p>Si no enviaste este mensaje, puedes ignorar este correo.</p>"
                        + "<p>Equipo de MediSync</p>");
    }

    /** Cuenta el envío o rechaza si se pasa del límite (por correo y en total). */
    private synchronized void registrarEnvio(String correo) {
        Instant ahora = reloj.instant();
        Instant desde = ahora.minus(VENTANA);
        descartarAnteriores(enviosTotales, desde);
        enviosPorCorreo.values().removeIf(envios -> {
            descartarAnteriores(envios, desde);
            return envios.isEmpty();
        });

        Deque<Instant> delCorreo = enviosPorCorreo.computeIfAbsent(correo, clave -> new ArrayDeque<>());
        if (delCorreo.size() >= MENSAJES_POR_CORREO || enviosTotales.size() >= MENSAJES_EN_TOTAL) {
            if (delCorreo.isEmpty()) {
                enviosPorCorreo.remove(correo);
            }
            throw new DemasiadosMensajesException(
                    "Se enviaron demasiados mensajes. Inténtelo de nuevo más tarde.");
        }
        delCorreo.addLast(ahora);
        enviosTotales.addLast(ahora);
    }

    private static void descartarAnteriores(Deque<Instant> envios, Instant desde) {
        while (!envios.isEmpty() && !envios.peekFirst().isAfter(desde)) {
            envios.removeFirst();
        }
    }

    private static String requerido(String valor, String error) {
        if (valor == null || valor.isBlank()) {
            throw new DatosInvalidosException(error);
        }
        return valor.trim();
    }

    /** El nombre va en el asunto: sin saltos de línea. */
    private static String enUnaLinea(String texto) {
        return texto.replaceAll("\\s+", " ");
    }

    private static String escaparHtml(String texto) {
        return texto.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
    }
}
