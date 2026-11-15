package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.config.ActorSistema;
import com.grupo2_sem2_2026.medisync.dto.DestinatarioDTO;
import com.grupo2_sem2_2026.medisync.dto.NotificacionDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.ConsultaInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.PacienteInexistenteException;
import com.grupo2_sem2_2026.medisync.model.Consulta;
import com.grupo2_sem2_2026.medisync.model.EstadoReserva;
import com.grupo2_sem2_2026.medisync.model.Medico;
import com.grupo2_sem2_2026.medisync.model.Notificacion;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Pase;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.repository.ConsultaRepository;
import com.grupo2_sem2_2026.medisync.repository.NotificacionRepository;
import com.grupo2_sem2_2026.medisync.repository.PaseRepository;
import com.grupo2_sem2_2026.medisync.repository.ReservaRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

import java.time.Clock;
import java.time.Duration;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.List;

/**
 * Notificaciones por los tres canales (correo Resend, push Firebase e
 * interfaz), con las integraciones externas aisladas en la capa de
 * integraciones. Soporta RF-04, RF-16, RF-17, RF-27 y RF-35; RNF-10: envío
 * ≤ 5 min desde el evento con al menos 1 reintento por canal.
 *
 * <p>Correo y push salen en un hilo secundario ({@link EnvioNotificacionesExternas})
 * y, si hay una transacción en curso, recién cuando confirma: si el evento se
 * revierte, no se avisa nada que no ocurrió.</p>
 */
@Service
public class NotificacionService {

    private static final DateTimeFormatter FORMATO_FECHA = DateTimeFormatter.ofPattern("dd/MM/yyyy");
    private static final DateTimeFormatter FORMATO_HORA = DateTimeFormatter.ofPattern("HH:mm");
    private static final ZoneId ZONA_MONTEVIDEO = ZoneId.of("America/Montevideo");
    private static final Duration ANTICIPACION_RECORDATORIO = Duration.ofHours(48);

    private final EnvioNotificacionesExternas envioExterno;
    private final NotificacionRepository notificacionRepository;
    private final UsuarioRepository usuarioRepository;
    private final ConsultaRepository consultaRepository;
    private final PaseRepository paseRepository;
    private final ReservaRepository reservaRepository;
    private final TokenFcmService tokenFcmService;

    /** Reloj de "ahora" en Montevideo; reemplazable solo desde los tests. */
    private Clock reloj = Clock.system(ZONA_MONTEVIDEO);

    public NotificacionService(
            EnvioNotificacionesExternas envioExterno,
            NotificacionRepository notificacionRepository,
            UsuarioRepository usuarioRepository,
            ConsultaRepository consultaRepository,
            PaseRepository paseRepository,
            ReservaRepository reservaRepository,
            TokenFcmService tokenFcmService
    ) {
        this.envioExterno = envioExterno;
        this.notificacionRepository = notificacionRepository;
        this.usuarioRepository = usuarioRepository;
        this.consultaRepository = consultaRepository;
        this.paseRepository = paseRepository;
        this.reservaRepository = reservaRepository;
        this.tokenFcmService = tokenFcmService;
    }

    void setReloj(Clock reloj) {
        this.reloj = reloj;
    }

    /** RF-16 — Aviso al paciente de que su consulta fue cargada en la historia clínica (3 canales). */
    @Transactional
    public void notificarConsultaDisponible(Long pacienteId, Long consultaId) {
        Paciente paciente = buscarPaciente(pacienteId);
        Consulta consulta = consultaRepository.findById(consultaId)
                .orElseThrow(() -> new ConsultaInexistenteException("La consulta a notificar no existe."));
        notificar(paciente, consulta, null, "Nueva consulta en su historia clínica",
                "Los datos de su consulta ya están disponibles en su historia clínica.");
    }

    /** RF-27 — Correo con el enlace de activación de un solo uso (cuenta sin contraseña). */
    public void enviarCorreoActivacion(String email, String enlaceActivacion) {
        String asunto = "Activación de cuenta - MediSync";
        String enlaceEscapado = enlaceActivacion != null ? enlaceActivacion.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;") : "";
        // la vigencia de 1 hora es la del código en Supabase (Email OTP Expiration = 3600 s)
        String contenidoHtml = "<p>Bienvenido/a a MediSync.</p>"
                + "<p>Para activar tu cuenta y definir tu contraseña, ingresa al siguiente enlace:</p>"
                + "<p><a href=\"" + enlaceEscapado + "\">Activar mi cuenta</a></p>"
                + "<p>El enlace vence en 1 hora y se puede usar una sola vez. "
                + "Si vence, comunícate con un administrador.</p>";
        enviarTrasConfirmar(() -> envioExterno.enviarCorreo(email, asunto, contenidoHtml));
    }

    /** RF-04 — Correo con el enlace de recuperación de contraseña. */
    public void enviarCorreoRecuperacion(String email, String enlaceRecuperacion) {
        String asunto = "Recuperación de contraseña - MediSync";
        // la vigencia de 1 hora es la del código en Supabase (Email OTP Expiration = 3600 s)
        String contenidoHtml = "<p>Recibimos una solicitud para restablecer la contraseña de tu cuenta de MediSync.</p>"
                + "<p><a href=\"" + escaparHtml(enlaceRecuperacion) + "\">Restablecer mi contraseña</a></p>"
                + "<p>El enlace vence en 1 hora y se puede usar una sola vez. "
                + "Si no pediste el cambio, ignora este correo: tu contraseña sigue siendo la misma.</p>";
        enviarTrasConfirmar(() -> envioExterno.enviarCorreo(email, asunto, contenidoHtml));
    }

    /**
     * RF-35 — Reservas con la consulta dentro de las próximas 48 hs y sin recordatorio. La
     * ventana abarca todo el plazo, no solo la marca de las 48 hs, para no perder reservas
     * cuando la tarea no corre un rato (Render pausa las tareas sin tráfico).
     */
    @Transactional(readOnly = true)
    public List<Long> buscarReservasParaRecordar() {
        LocalDateTime ahora = LocalDateTime.now(reloj);
        LocalDateTime limite = ahora.plus(ANTICIPACION_RECORDATORIO);
        return reservaRepository.buscarSinRecordatorio(ahora.toLocalDate(), limite.toLocalDate()).stream()
                .filter(reserva -> {
                    LocalDateTime consulta = LocalDateTime.of(reserva.getFecha(), reserva.getHora());
                    return consulta.isAfter(ahora) && !consulta.isAfter(limite);
                })
                .map(ReservaOrden::getId)
                .toList();
    }

    /**
     * RF-35 (individual) — Recordatorio de una reserva a 48 hs de la consulta (3 canales).
     * Bloquea la reserva: si ya tiene recordatorio o se canceló mientras tanto, no hace nada.
     */
    @ActorSistema("RECORDATORIOS")
    @Transactional
    public void notificarRecordatorio(Long reservaId) {
        ReservaOrden reserva = reservaRepository.bloquearReservaParaRecordatorio(reservaId).orElse(null);
        if (reserva == null || reserva.getEstado() == EstadoReserva.CANCELADO
                || notificacionRepository.existsByReservaId(reservaId)) {
            return;
        }
        Medico medico = reserva.getTurno().getMedico();
        notificar(reserva.getPaciente(), null, reserva, "Recordatorio de consulta",
                "Le recordamos su consulta de " + reserva.getTurno().getEspecialidad().getNombre()
                        + " con " + medico.getNombre() + " " + medico.getApellido()
                        + " el " + reserva.getFecha().format(FORMATO_FECHA)
                        + " a las " + reserva.getHora().format(FORMATO_HORA) + ".");
    }

    /** Interfaz — Notificaciones del paciente autenticado, primero las más recientes. */
    @Transactional(readOnly = true)
    public Page<NotificacionDTO> listarNotificaciones(SesionDTO sesion, Pageable pageable) {
        Paciente paciente = PacienteDeSesion.resolver(sesion, usuarioRepository, "consultar sus notificaciones");
        return notificacionRepository.findByPacienteIdOrderByFechaEnvioDescIdDesc(paciente.getId(), pageable)
                .map(notificacion -> new NotificacionDTO(
                        notificacion.getId(), notificacion.getMensaje(), notificacion.getFechaEnvio()
                ));
    }

    /** Soporte RF-17 — Aviso al paciente de que se otorgó un pase a su nombre (3 canales). */
    @Transactional
    public void notificarPaseOtorgado(Long pacienteId, Long paseId) {
        Paciente paciente = buscarPaciente(pacienteId);
        Pase pase = paseRepository.findById(paseId)
                .orElseThrow(() -> new IllegalArgumentException("El pase a notificar no existe."));
        notificar(paciente, pase.getConsulta(), null, "Nuevo pase otorgado",
                "Se le otorgó un pase para la especialidad " + pase.getEspecialidad().getNombre()
                        + ", válido hasta el " + pase.getFechaValidez().format(FORMATO_FECHA) + ".");
    }

    private Paciente buscarPaciente(Long pacienteId) {
        return usuarioRepository.findById(pacienteId)
                .filter(Paciente.class::isInstance)
                .map(Paciente.class::cast)
                .orElseThrow(() -> new PacienteInexistenteException("El paciente a notificar no existe."));
    }

    /**
     * Interfaz: se persiste en la misma transacción del evento (atómica con él).
     * Correo y push son best-effort con reintento: su falla se registra pero no
     * revierte el evento de negocio ya confirmado por el médico.
     *
     * <p>El push sale por token (D9): un mensaje por cada dispositivo registrado
     * del paciente, cada uno con su propio reintento/fallo; sin tokens, el push
     * simplemente no se envía (paciente sin la app) y el correo sigue igual.</p>
     */
    private void notificar(Paciente paciente, Consulta consulta, ReservaOrden reserva, String titulo, String mensaje) {
        Notificacion notificacion = new Notificacion();
        notificacion.setPaciente(paciente);
        notificacion.setConsulta(consulta);
        notificacion.setReserva(reserva);
        notificacion.setMensaje(mensaje);
        notificacionRepository.save(notificacion);

        DestinatarioDTO destino = new DestinatarioDTO(paciente.getCorreo(), null, paciente.getId());
        String contenidoHtml = "<p>" + escaparHtml(mensaje) + "</p>";
        enviarTrasConfirmar(() -> {
            envioExterno.enviarCorreo(destino.email(), titulo, contenidoHtml);
            tokenFcmService.tokensDe(paciente.getId()).forEach(token ->
                    envioExterno.enviarPush(new DestinatarioDTO(destino.email(), token, paciente.getId()), titulo, mensaje));
        });
    }

    /**
     * Dentro de una transacción, deja el envío para después del commit (patrón de
     * UsuarioService.eliminarCuentaAuthTrasCommit); sin transacción, lo pide ya.
     * En los dos casos el envío en sí corre en otro hilo.
     */
    private static void enviarTrasConfirmar(Runnable envio) {
        if (TransactionSynchronizationManager.isSynchronizationActive()) {
            TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
                @Override
                public void afterCommit() {
                    envio.run();
                }
            });
        } else {
            envio.run();
        }
    }

    private static String escaparHtml(String texto) {
        return texto.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
    }
}
