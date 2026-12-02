package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.config.ActorSistema;
import com.grupo2_sem2_2026.medisync.dto.DestinatarioDTO;
import com.grupo2_sem2_2026.medisync.dto.NotificacionDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.ConsultaInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.NotificacionInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.PacienteInexistenteException;
import com.grupo2_sem2_2026.medisync.model.Consulta;
import com.grupo2_sem2_2026.medisync.model.EstadoPase;
import com.grupo2_sem2_2026.medisync.model.EstadoReserva;
import com.grupo2_sem2_2026.medisync.model.Medico;
import com.grupo2_sem2_2026.medisync.model.Notificacion;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Pase;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.model.Usuario;
import com.grupo2_sem2_2026.medisync.repository.ConsultaRepository;
import com.grupo2_sem2_2026.medisync.repository.NotificacionRepository;
import com.grupo2_sem2_2026.medisync.repository.PaseRepository;
import com.grupo2_sem2_2026.medisync.repository.ReservaRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

import java.time.Clock;
import java.time.Duration;
import java.time.LocalDate;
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
    static final String TITULO_ACTIVACION = "Activación de cuenta";
    static final String TITULO_RECUPERACION = "Recuperación de contraseña";
    static final String TITULO_RECORDATORIO = "Recordatorio de consulta";
    static final String TITULO_CONSULTA = "Nueva consulta en tu historia clínica";
    static final String TITULO_PASE = "Nuevo pase otorgado";
    static final String TITULO_SANCION_INASISTENCIA = "Reserva expirada por inasistencia";
    static final String TITULO_PASE_POR_VENCER = "Pase por vencer";
    /** Días de anticipación del aviso de vencimiento de un pase (igual que el aviso del inicio). */
    static final int DIAS_AVISO_VENCIMIENTO_PASE = 7;
    private static final String INICIO_MENSAJE_PASE = "Te otorgaron un pase";
    /** Comienzo que usaba el aviso de pase antes del tuteo: lo siguen teniendo las filas viejas. */
    private static final String INICIO_MENSAJE_PASE_ANTERIOR = "Se le otorgó un pase";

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
        notificar(paciente, consulta, null, TITULO_CONSULTA,
                "Los datos de tu consulta ya están disponibles en tu historia clínica.");
    }

    /**
     * RF-27 — Correo con el enlace de activación de un solo uso (cuenta sin contraseña).
     *
     * <p>En la interfaz queda solo un aviso de bienvenida, sin el enlace. Se guarda en la
     * transacción del alta (con su actor de auditoría): fuera de una transacción no se
     * guarda, porque esa escritura no tendría actor.</p>
     */
    public void enviarCorreoActivacion(String email, String enlaceActivacion) {
        if (TransactionSynchronizationManager.isActualTransactionActive()) {
            usuarioRepository.buscarPorCorreo(email).ifPresent(usuario -> guardarAviso(usuario,
                    TITULO_ACTIVACION,
                    "Te damos la bienvenida a MediSync. Te enviamos a tu correo el enlace para activar tu cuenta."));
        }
        String asunto = "Activación de cuenta - MediSync";
        String enlaceEscapado = enlaceActivacion != null ? enlaceActivacion.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;") : "";
        // la vigencia de 1 hora es la del código en Supabase (Email OTP Expiration = 3600 s)
        String contenidoHtml = "<p>Te damos la bienvenida a MediSync.</p>"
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
                + "Si no solicitaste el cambio, ignora este correo: tu contraseña sigue siendo la misma.</p>";
        enviarTrasConfirmar(() -> envioExterno.enviarCorreo(email, asunto, contenidoHtml));
    }

    /**
     * Verificación en dos pasos — Correo con el código de 6 dígitos (inicio de sesión o
     * confirmación al activarla). Es un correo de seguridad: no depende de la
     * preferencia de avisos por correo y no deja aviso en la interfaz. Sale después del
     * commit, cuando el código ya quedó guardado.
     *
     * @param paraActivar {@code true} si el código confirma la activación desde el perfil
     */
    public void enviarCodigoDosPasos(String email, String codigo, int minutosDeVigencia, boolean paraActivar) {
        String asunto = paraActivar
                ? "Código para activar la verificación en dos pasos - MediSync"
                : "Código de inicio de sesión - MediSync";
        String motivo = paraActivar
                ? "Para activar la verificación en dos pasos en tu cuenta de MediSync, ingresa este código:"
                : "Para terminar de iniciar sesión en MediSync, ingresa este código:";
        String contenidoHtml = "<p>" + motivo + "</p>"
                + "<p style=\"font-size:24px;font-weight:bold;letter-spacing:4px\">" + escaparHtml(codigo) + "</p>"
                + "<p>El código vence en " + minutosDeVigencia + " minutos y se puede usar una sola vez. "
                + "Si no fuiste tú, ignora este correo y cambia tu contraseña.</p>";
        enviarTrasConfirmar(() -> envioExterno.enviarCorreo(email, asunto, contenidoHtml));
    }

    /**
     * RF-04 — Aviso en la interfaz de que se envió el enlace de recuperación al correo
     * (el enlace en sí va solo por correo). La solicitud llega sin sesión: escribe como
     * proceso del sistema.
     */
    @ActorSistema("RECUPERACION_PASSWORD")
    @Transactional
    public void avisarRecuperacionEnviada(String email) {
        usuarioRepository.buscarPorCorreo(email).ifPresent(usuario -> guardarAviso(usuario,
                TITULO_RECUPERACION,
                "Te enviamos a tu correo un enlace para restablecer tu contraseña. "
                        + "Si no lo solicitaste, ignóralo: tu contraseña sigue siendo la misma."));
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
        notificar(reserva.getPaciente(), null, reserva, TITULO_RECORDATORIO,
                "Te recordamos tu consulta de " + reserva.getTurno().getEspecialidad().getNombre()
                        + " con " + medico.getNombre() + " " + medico.getApellido()
                        + " el " + reserva.getFecha().format(FORMATO_FECHA)
                        + " a las " + reserva.getHora().format(FORMATO_HORA) + ".");
    }

    /**
     * RN-15 — Aviso al paciente de que su reserva expiró por no presentarse en término y de la
     * sanción aplicada. Se llama dentro de la transacción de la expiración: el aviso se guarda
     * sin reserva de origen (no cuenta como recordatorio) y el correo sale tras el commit.
     * Solo avisa a pacientes activos; el correo, si tiene uno cargado y no apagó los avisos por correo.
     */
    public void notificarSancionPorInasistencia(ReservaOrden reserva, boolean paseConsumido) {
        Paciente paciente = reserva.getPaciente();
        if (paciente == null || !paciente.isActivo()) {
            return;
        }
        Medico medico = reserva.getTurno().getMedico();
        String mensaje = "Tu reserva de " + reserva.getTurno().getEspecialidad().getNombre()
                + " con " + medico.getNombre() + " " + medico.getApellido()
                + " del " + reserva.getFecha().format(FORMATO_FECHA)
                + " a las " + reserva.getHora().format(FORMATO_HORA)
                + " expiró porque no te presentaste al menos 15 minutos antes de la consulta."
                + (paseConsumido
                        ? " Como sanción por no asistir sin cancelar en plazo, el pase utilizado fue consumido y se perdió."
                        : "");
        guardarAviso(paciente, TITULO_SANCION_INASISTENCIA, mensaje);

        // Como el resto de los avisos: el correo respeta la preferencia del paciente;
        // la bandeja y el push salen siempre.
        String correo = paciente.getCorreo();
        boolean tieneCorreo = correo != null && !correo.isBlank() && paciente.isNotificacionesEmail();
        String contenidoHtml = "<p>" + escaparHtml(mensaje) + "</p>";
        enviarTrasConfirmar(() -> {
            if (tieneCorreo) {
                envioExterno.enviarCorreo(correo, TITULO_SANCION_INASISTENCIA, contenidoHtml);
            }
            tokenFcmService.tokensDe(paciente.getId()).forEach(token ->
                    envioExterno.enviarPush(new DestinatarioDTO(correo, token, paciente.getId()),
                            TITULO_SANCION_INASISTENCIA, mensaje));
        });
    }

    /** Interfaz — Notificaciones del usuario autenticado (cualquier perfil), primero las más recientes. */
    @Transactional(readOnly = true)
    public Page<NotificacionDTO> listarNotificaciones(SesionDTO sesion, Pageable pageable) {
        return notificacionRepository.listarDelUsuario(usuarioIdDe(sesion), pageable)
                .map(notificacion -> new NotificacionDTO(
                        notificacion.getId(), tituloDe(notificacion), notificacion.getMensaje(),
                        notificacion.getFechaEnvio(), notificacion.isLeida()
                ));
    }

    /** Interfaz — Cuántas notificaciones del usuario autenticado están sin leer (marca de la campana). */
    @Transactional(readOnly = true)
    public long contarNoLeidas(SesionDTO sesion) {
        return notificacionRepository.contarNoLeidas(usuarioIdDe(sesion));
    }

    /** Interfaz — Marca como leídas todas las notificaciones del usuario autenticado. */
    @Transactional
    public void marcarLeidas(SesionDTO sesion) {
        notificacionRepository.marcarLeidas(usuarioIdDe(sesion));
    }

    /**
     * Interfaz — Borra una notificación de la bandeja del usuario autenticado. Solo la
     * oculta: el correo y el push ya enviados no cambian, y un recordatorio borrado no
     * se vuelve a enviar.
     *
     * @throws NotificacionInexistenteException no existe, es de otro usuario o ya estaba borrada
     */
    @Transactional
    public void ocultar(SesionDTO sesion, Long notificacionId) {
        if (notificacionId == null
                || notificacionRepository.ocultar(notificacionId, usuarioIdDe(sesion)) == 0) {
            throw new NotificacionInexistenteException("La notificación no existe.");
        }
    }

    /** Interfaz — Borra de la bandeja todas las notificaciones del usuario autenticado. */
    @Transactional
    public void ocultarTodas(SesionDTO sesion) {
        notificacionRepository.ocultarTodas(usuarioIdDe(sesion));
    }

    /**
     * Título a mostrar. Si la fila no lo trae (la crea código anterior a V7, como el
     * backend de otra rama que corre los recordatorios contra la misma base), se deduce
     * de su origen con la misma regla de la V7. Solo mira si hay reserva o consulta,
     * sin cargarlas.
     */
    static String tituloDe(Notificacion notificacion) {
        String titulo = notificacion.getTitulo();
        if (titulo != null && !titulo.isBlank()) {
            return titulo;
        }
        if (notificacion.getReserva() != null) {
            return TITULO_RECORDATORIO;
        }
        if (notificacion.getConsulta() != null) {
            String mensaje = notificacion.getMensaje();
            boolean esPase = mensaje != null
                    && (mensaje.startsWith(INICIO_MENSAJE_PASE) || mensaje.startsWith(INICIO_MENSAJE_PASE_ANTERIOR));
            return esPase ? TITULO_PASE : TITULO_CONSULTA;
        }
        return null;
    }

    /** Id de {@code public.usuario} de la sesión (el mismo que usa la auditoría). */
    private static Long usuarioIdDe(SesionDTO sesion) {
        try {
            long id = Long.parseLong(sesion.usuarioId());
            if (id > 0) return id;
        } catch (NullPointerException | NumberFormatException ignorada) {
            // cae al rechazo de abajo
        }
        throw new AccessDeniedException("La sesión no identifica a un usuario.");
    }

    /** Soporte RF-17 — Aviso al paciente de que se otorgó un pase a su nombre (3 canales). */
    @Transactional
    public void notificarPaseOtorgado(Long pacienteId, Long paseId) {
        Paciente paciente = buscarPaciente(pacienteId);
        Pase pase = paseRepository.findById(paseId)
                .orElseThrow(() -> new IllegalArgumentException("El pase a notificar no existe."));
        notificar(paciente, pase.getConsulta(), null, TITULO_PASE,
                INICIO_MENSAJE_PASE + " para la especialidad " + pase.getEspecialidad().getNombre()
                        + ", válido hasta el " + pase.getFechaValidez().format(FORMATO_FECHA) + ".");
    }

    /**
     * Pases habilitados que vencen dentro de los próximos
     * {@value #DIAS_AVISO_VENCIMIENTO_PASE} días (hoy incluido), para avisar al paciente.
     */
    @Transactional(readOnly = true)
    public List<Long> buscarPasesPorVencer() {
        LocalDate hoy = LocalDate.now(reloj);
        return paseRepository.buscarHabilitadosQueVencenEntre(hoy, hoy.plusDays(DIAS_AVISO_VENCIMIENTO_PASE));
    }

    /**
     * Aviso al paciente de que su pase está por vencer (3 canales), una sola vez por
     * vencimiento: si el médico lo renueva, la nueva fecha se vuelve a avisar. Bloquea el
     * pase y revalida: si ya se usó o se renovó fuera de la ventana, no hace nada.
     */
    @ActorSistema("AVISO_VENCIMIENTO_PASE")
    @Transactional
    public void notificarPasePorVencer(Long paseId) {
        Pase pase = paseRepository.bloquearPorId(paseId).orElse(null);
        LocalDate hoy = LocalDate.now(reloj);
        if (pase == null || pase.getEstado() != EstadoPase.HABILITADO || pase.getConsulta() == null
                || pase.getFechaValidez().isBefore(hoy)
                || pase.getFechaValidez().isAfter(hoy.plusDays(DIAS_AVISO_VENCIMIENTO_PASE))) {
            return;
        }
        String mensaje = mensajePasePorVencer(pase);
        if (notificacionRepository.existsByConsultaIdAndTituloAndMensaje(
                pase.getConsulta().getId(), TITULO_PASE_POR_VENCER, mensaje)) {
            return;
        }
        notificar(pase.getPaciente(), pase.getConsulta(), null, TITULO_PASE_POR_VENCER, mensaje);
    }

    static String mensajePasePorVencer(Pase pase) {
        return "Tu pase para la especialidad " + pase.getEspecialidad().getNombre()
                + " vence el " + pase.getFechaValidez().format(FORMATO_FECHA)
                + ". Si lo necesitas, pide a tu médico que lo renueve.";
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
        notificacion.setUsuario(paciente);
        notificacion.setPaciente(paciente);
        notificacion.setTitulo(titulo);
        notificacion.setConsulta(consulta);
        notificacion.setReserva(reserva);
        notificacion.setMensaje(mensaje);
        notificacionRepository.save(notificacion);

        DestinatarioDTO destino = new DestinatarioDTO(paciente.getCorreo(), null, paciente.getId());
        String contenidoHtml = "<p>" + escaparHtml(mensaje) + "</p>";
        boolean enviarCorreo = paciente.isNotificacionesEmail();
        enviarTrasConfirmar(() -> {
            if (enviarCorreo) {
                envioExterno.enviarCorreo(destino.email(), titulo, contenidoHtml);
            }
            tokenFcmService.tokensDe(paciente.getId()).forEach(token ->
                    envioExterno.enviarPush(new DestinatarioDTO(destino.email(), token, paciente.getId()), titulo, mensaje));
        });
    }

    /**
     * Aviso de cuenta solo para la interfaz (sin reserva ni consulta de origen): el correo
     * correspondiente lo envía quien lo llama. A un paciente también se le asigna como tal.
     */
    private void guardarAviso(Usuario usuario, String titulo, String mensaje) {
        Notificacion notificacion = new Notificacion();
        notificacion.setUsuario(usuario);
        if (usuario instanceof Paciente paciente) {
            notificacion.setPaciente(paciente);
        }
        notificacion.setTitulo(titulo);
        notificacion.setMensaje(mensaje);
        notificacionRepository.save(notificacion);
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
