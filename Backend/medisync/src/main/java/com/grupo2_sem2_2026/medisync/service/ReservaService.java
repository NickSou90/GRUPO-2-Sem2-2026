package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.config.ActorSistema;
import com.grupo2_sem2_2026.medisync.dto.ConsultorioDTO;
import com.grupo2_sem2_2026.medisync.dto.EspecialidadDTO;
import com.grupo2_sem2_2026.medisync.dto.FiltroReservasPaciente;
import com.grupo2_sem2_2026.medisync.dto.OrdenDTO;
import com.grupo2_sem2_2026.medisync.dto.OtorgarPaseRequest;
import com.grupo2_sem2_2026.medisync.dto.PaseDTO;
import com.grupo2_sem2_2026.medisync.dto.PasePacienteDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservaDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservaDetalleDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservaParaEmisionDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservaRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.CancelacionFueraDePlazoException;
import com.grupo2_sem2_2026.medisync.exception.CapacidadTurnoAgotadaException;
import com.grupo2_sem2_2026.medisync.exception.ConsultaInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.EspecialidadInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.OrdenFechaInvalidaException;
import com.grupo2_sem2_2026.medisync.exception.OrdenInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.PaseRequeridoException;
import com.grupo2_sem2_2026.medisync.exception.PacienteInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.PaseFueraDePlazoException;
import com.grupo2_sem2_2026.medisync.exception.PresentacionFueraDePlazoException;
import com.grupo2_sem2_2026.medisync.exception.ReservaNoCancelableException;
import com.grupo2_sem2_2026.medisync.exception.ReservaNoPermitidaException;
import com.grupo2_sem2_2026.medisync.exception.ReservaInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.TurnoInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.VigenciaPaseInvalidaException;
import com.grupo2_sem2_2026.medisync.model.Consulta;
import com.grupo2_sem2_2026.medisync.model.Consultorio;
import com.grupo2_sem2_2026.medisync.model.DiaSemana;
import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.EstadoPase;
import com.grupo2_sem2_2026.medisync.model.EstadoReserva;
import com.grupo2_sem2_2026.medisync.model.EstadoTurno;
import com.grupo2_sem2_2026.medisync.model.Funcionario;
import com.grupo2_sem2_2026.medisync.model.Medico;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Pase;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import com.grupo2_sem2_2026.medisync.model.Usuario;
import com.grupo2_sem2_2026.medisync.repository.ConsultaRepository;
import com.grupo2_sem2_2026.medisync.repository.PaseRepository;
import com.grupo2_sem2_2026.medisync.repository.ReservaRepository;
import com.grupo2_sem2_2026.medisync.repository.EspecialidadRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import com.grupo2_sem2_2026.medisync.integration.PdfGenerator;
import com.grupo2_sem2_2026.medisync.integration.SupabaseStorageIntegration;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.Duration;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;

/**
 * Ciclo de vida de la orden de consulta (RF-08 a RF-11, RF-17, RF-23): reserva,
 * cancelación, consulta, pases habilitantes y emisión de la orden en PDF.
 * Reglas concentradas: RN-01/02/04/05/06/08/13/14/15.
 */
@Service
public class ReservaService {

    private static final ZoneId ZONA_MONTEVIDEO = ZoneId.of("America/Montevideo");

    private final UsuarioRepository usuarioRepository;
    private final ReservaRepository reservaRepository;
    private final PaseRepository paseRepository;
    private final EspecialidadRepository especialidadRepository;
    private final ConsultaRepository consultaRepository;
    private final NotificacionService notificacionService;
    private final PdfGenerator pdfGenerator;
    private final SupabaseStorageIntegration storage;

    /** Reloj de "ahora" en Montevideo; reemplazable solo desde los tests. */
    private Clock reloj = Clock.system(ZONA_MONTEVIDEO);

    /** RN-06: anticipación mínima con la que el paciente debe presentarse en ventanilla. */
    private static final Duration ANTICIPACION_PRESENTACION = Duration.ofMinutes(15);

    /** RN-05: antelación mínima para que el paciente pueda cancelar su reserva. */
    private static final Duration ANTELACION_CANCELACION = Duration.ofHours(48);

    public ReservaService(
            UsuarioRepository usuarioRepository,
            ReservaRepository reservaRepository,
            PaseRepository paseRepository,
            EspecialidadRepository especialidadRepository,
            ConsultaRepository consultaRepository,
            NotificacionService notificacionService,
            PdfGenerator pdfGenerator,
            SupabaseStorageIntegration storage
    ) {
        this.usuarioRepository = usuarioRepository;
        this.reservaRepository = reservaRepository;
        this.paseRepository = paseRepository;
        this.especialidadRepository = especialidadRepository;
        this.consultaRepository = consultaRepository;
        this.notificacionService = notificacionService;
        this.pdfGenerator = pdfGenerator;
        this.storage = storage;
    }

    /**
     * RF-08 — CU 2.2 Reservar Orden (crítico): registra la reserva en la hora
     * elegida del turno y asigna el número de orden. El paciente sale de la sesión
     * autenticada (RN-08) y el médico queda implícito en el turno.
     *
     * @throws ReservaNoPermitidaException    RN-08 — cuenta Médico no puede reservar
     * @throws CapacidadTurnoAgotadaException RN-04 — máximo de números alcanzado, o la hora ya fue tomada
     * @throws DatosInvalidosException         la hora no pertenece a la grilla del turno
     * @throws PaseRequeridoException          RN-02 — especialidad exige pase y no hay vigente
     * @throws TurnoInexistenteException       turno o fecha no disponibles
     *
     * RN-14: al reservar, el pase pasa a estado EN_USO.
     */
    void setReloj(Clock reloj) {
        this.reloj = reloj;
    }

    @Transactional
    public ReservaDTO reservarOrden(SesionDTO sesion, ReservaRequest request) {
        if (request == null || request.turnoId() == null || request.fecha() == null || request.hora() == null) {
            throw new DatosInvalidosException("El turno, la fecha y la hora son obligatorios.");
        }

        if (sesion == null || sesion.perfil() != Perfil.PACIENTE) {
            throw new ReservaNoPermitidaException("Solo un paciente autenticado puede reservar.");
        }
        Long usuarioId;
        try {
            usuarioId = Long.valueOf(sesion.usuarioId());
        } catch (NumberFormatException exception) {
            throw new ReservaNoPermitidaException("La sesión no identifica un paciente válido.");
        }
        Usuario usuario = usuarioRepository.findById(usuarioId)
                .orElseThrow(() -> new ReservaNoPermitidaException(
                        "La sesión no identifica un paciente válido."
                ));
        if (!(usuario instanceof Paciente paciente) || !paciente.isRegistrado() || !paciente.isActivo()) {
            throw new ReservaNoPermitidaException("Solo un paciente con cuenta activa puede reservar.");
        }

        TurnoSemanal turno = reservaRepository.bloquearTurnoParaReserva(request.turnoId())
                .orElseThrow(() -> new TurnoInexistenteException("El turno solicitado no existe."));
        validarDisponibilidad(turno, request.fecha(), request.hora());
        if (turno.getEspecialidad() == null || turno.getMedico() == null) {
            throw new TurnoInexistenteException("El turno no tiene médico y especialidad configurados.");
        }
        Especialidad especialidad = especialidadRepository.bloquearPorId(turno.getEspecialidad().getId())
                .orElseThrow(() -> new EspecialidadInexistenteException(
                        "La especialidad del turno ya no existe."
                ));
        turno.setEspecialidad(especialidad);

        if (reservaRepository.existeReservaActivaDelPaciente(paciente.getId(), turno.getId(), request.fecha())) {
            throw new ReservaNoPermitidaException("Ya tiene una reserva para ese turno en esa fecha.");
        }

        long reservasActivas = reservaRepository.contarReservasActivas(turno.getId(), request.fecha());
        if (reservasActivas >= turno.getCantidadCupos()) {
            throw new CapacidadTurnoAgotadaException("El turno no tiene cupos disponibles para esa fecha.");
        }

        // La hora la elige el paciente: debe ser de la grilla y estar libre. El bloqueo
        // del turno serializa dos reservas simultáneas sobre la misma hora.
        if (!turno.getHoras().contains(request.hora())) {
            throw new DatosInvalidosException("La hora indicada no corresponde a la grilla del turno.");
        }
        boolean horaOcupada = reservaRepository.buscarActivasPorTurnoYFecha(turno.getId(), request.fecha())
                .stream()
                .anyMatch(activa -> request.hora().equals(activa.getHora()));
        if (horaOcupada) {
            throw new CapacidadTurnoAgotadaException("La hora seleccionada ya no está disponible para esa fecha.");
        }

        Pase pase = null;
        if (especialidad.isRequierePase()) {
            pase = paseRepository.buscarPaseHabilitado(
                            paciente.getId(),
                            especialidad.getId(),
                            request.fecha()
                    )
                    .orElseThrow(() -> new PaseRequeridoException(
                            "La especialidad requiere un pase habilitado y vigente."
                    ));
            pase.setEstado(EstadoPase.EN_USO);
        }

        int numero = primerNumeroLibre(reservaRepository.numerosEnUso(turno.getId(), request.fecha()));
        ReservaOrden reserva = new ReservaOrden();
        reserva.setFecha(request.fecha());
        reserva.setHora(request.hora());
        reserva.setNumero(numero);
        reserva.setEstado(EstadoReserva.RESERVADO);
        reserva.setPaciente(paciente);
        reserva.setTurno(turno);
        reserva.setPase(pase);

        if (pase != null) {
            paseRepository.save(pase);
        }
        ReservaOrden guardada = reservaRepository.save(reserva);
        return convertirReserva(guardada);
    }

    /**
     * Menor número de orden (desde 1) que ninguna reserva activa del turno y la fecha está
     * usando. Como el turno está bloqueado y hay menos reservas activas que cupos, siempre
     * cabe dentro del cupo.
     *
     * @param enUso números ocupados por reservas no canceladas, de menor a mayor
     */
    private static int primerNumeroLibre(List<Integer> enUso) {
        int candidato = 1;
        for (int numero : enUso) {
            if (numero == candidato) {
                candidato++;
            } else if (numero > candidato) {
                break;
            }
        }
        return candidato;
    }

    /**
     * Valida que el turno esté disponible para la fecha indicada.
     * RN-06: el corte de "hoy" se toma contra la franja horaria elegida por el
     * paciente (no contra el inicio del turno): solo se reserva si todavía hay
     * tiempo para presentarse en ventanilla con la anticipación mínima; después
     * la orden ya no podría emitirse.
     */
    private void validarDisponibilidad(TurnoSemanal turno, LocalDate fecha, LocalTime horaElegida) {
        LocalDate hoy = LocalDate.now(reloj);
        // RN-06: para el turno de hoy solo se reserva la franja elegida si todavía
        // se llega a ventanilla con la anticipación mínima; después ya no podría
        // emitirse su orden.
        if (fecha.equals(hoy) && LocalTime.now(reloj)
                .isAfter(horaElegida.minus(ANTICIPACION_PRESENTACION))) {
            throw new TurnoInexistenteException(
                    "El turno de hoy ya no admite reservas: no queda tiempo para presentarse en ventanilla."
            );
        }
        boolean suspendidoSinFechaDeVigencia = turno.getEstadoTurno() != EstadoTurno.HABILITADO
                && turno.getFechaSuspension() == null;
        if (fecha.isBefore(hoy)
                || suspendidoSinFechaDeVigencia
                || (turno.getFechaSuspension() != null && !fecha.isBefore(turno.getFechaSuspension()))
                || turno.getDia() != convertirDia(fecha)) {
            throw new TurnoInexistenteException("El turno no está disponible para la fecha indicada.");
        }
    }

    /**
     * Hora de referencia para el corte de ventanilla (RN-06): se toma la franja
     * elegida por el paciente al reservar; si la reserva no la registra (datos
     * legados) se usa el inicio del turno, como se hacía antes del cambio.
     *
     * @param reserva reserva cuya franja se evalúa
     * @param turno   turno de la reserva; su hora de inicio ya fue validada no nula
     */
    private static LocalTime horaOInicio(ReservaOrden reserva, TurnoSemanal turno) {
        return reserva.getHora() != null ? reserva.getHora() : turno.getHoraInicio();
    }

    private DiaSemana convertirDia(LocalDate fecha) {
        return switch (fecha.getDayOfWeek()) {
            case MONDAY -> DiaSemana.LUNES;
            case TUESDAY -> DiaSemana.MARTES;
            case WEDNESDAY -> DiaSemana.MIERCOLES;
            case THURSDAY -> DiaSemana.JUEVES;
            case FRIDAY -> DiaSemana.VIERNES;
            case SATURDAY -> DiaSemana.SABADO;
            case SUNDAY -> DiaSemana.DOMINGO;
        };
    }

    private ReservaDTO convertirReserva(ReservaOrden reserva) {
        return new ReservaDTO(
                reserva.getId(),
                reserva.getPaciente().getId(),
                reserva.getTurno().getMedico().getId(),
                reserva.getTurno().getEspecialidad().getId(),
                reserva.getTurno().getId(),
                reserva.getFecha(),
                reserva.getNumero(),
                reserva.getEstado()
        );
    }

    /**
     * RF-23 — CU 4.3 Emitir Orden: valida la presentación en ventanilla,
     * genera el PDF y consume definitivamente el pase utilizado.
     */
    @Transactional
    public OrdenDTO emitirOrden(SesionDTO sesion, Long identificadorOrden) {
        Funcionario funcionario = funcionarioDeLaSesion(sesion);
        if (identificadorOrden == null) {
            throw new DatosInvalidosException("El identificador de orden es obligatorio.");
        }

        ReservaOrden reserva = reservaRepository.bloquearReservaParaEmision(identificadorOrden)
                .orElseThrow(() -> new OrdenInexistenteException(
                        "El identificador no corresponde a una orden válida."
                ));
        LocalDate hoy = LocalDate.now(reloj);
        if (!hoy.equals(reserva.getFecha())) {
            throw new OrdenFechaInvalidaException("La orden no corresponde al día de hoy y no puede emitirse.");
        }
        if (reserva.getEstado() == EstadoReserva.EXPIRADO) {
            throw new PresentacionFueraDePlazoException(
                    "La reserva expiró: no se presentó al menos 15 minutos antes de la consulta."
            );
        }
        if (reserva.getEstado() != EstadoReserva.RESERVADO) {
            throw new ReservaNoPermitidaException("La orden ya fue emitida o la reserva fue cancelada.");
        }
        TurnoSemanal turno = reserva.getTurno();
        if (turno == null || turno.getHoraInicio() == null || turno.getMedico() == null
                || turno.getEspecialidad() == null) {
            throw new ReservaNoPermitidaException("La reserva no tiene un turno válido para emitir la orden.");
        }
        // RN-06: la anticipación se mide contra la franja elegida por el paciente;
        // en reservas legadas sin hora se conserva el inicio del turno como límite.
        if (LocalTime.now(reloj).isAfter(horaOInicio(reserva, turno).minus(ANTICIPACION_PRESENTACION))) {
            throw new PresentacionFueraDePlazoException(
                    "La orden no puede emitirse: debe presentarse al menos 15 minutos antes de la consulta."
            );
        }

        Paciente paciente = reserva.getPaciente();
        Medico medico = turno.getMedico();
        byte[] pdf = pdfGenerator.generarOrdenPdf(reserva, turno, paciente, medico);

        if (reserva.getPase() != null) {
            Long paseId = reserva.getPase().getId();
            Pase pase = paseRepository.bloquearPorId(paseId)
                    .orElseThrow(() -> new ReservaNoPermitidaException(
                            "El pase asociado a la reserva ya no existe."
                    ));
            if (pase.getEstado() != EstadoPase.EN_USO) {
                throw new ReservaNoPermitidaException("El pase asociado ya no está disponible para esta orden.");
            }
            pase.setEstado(EstadoPase.CONSUMIDO);
            paseRepository.save(pase);
        }

        reserva.setFuncionario(funcionario);
        reserva.setEstado(EstadoReserva.EMITIDO);
        ReservaOrden emitida = reservaRepository.saveAndFlush(reserva);
        return new OrdenDTO(
                convertirReserva(emitida),
                "orden-" + emitida.getId() + ".pdf",
                pdf
        );
    }

    /**
     * RN-06 / RN-15 — IDs de las reservas RESERVADO cuyo plazo de presentación venció: de
     * fechas anteriores, o de hoy con la hora actual pasada la hora de la reserva menos 15 min.
     */
    @Transactional(readOnly = true)
    public List<Long> buscarReservasVencidasSinEmitir() {
        LocalDate hoy = LocalDate.now(reloj);
        LocalTime ahora = LocalTime.now(reloj);
        return reservaRepository.buscarReservadasHasta(hoy).stream()
                .filter(reserva -> reserva.getEstado() == EstadoReserva.RESERVADO)
                .filter(reserva -> plazoVencido(reserva, hoy, ahora))
                .map(ReservaOrden::getId)
                .toList();
    }

    private static boolean plazoVencido(ReservaOrden reserva, LocalDate hoy, LocalTime ahora) {
        if (reserva.getFecha().isBefore(hoy)) {
            return true;
        }
        return reserva.getFecha().equals(hoy)
                && ahora.isAfter(horaOInicio(reserva, reserva.getTurno()).minus(ANTICIPACION_PRESENTACION));
    }

    /**
     * RN-15 — Expira una reserva cuyo paciente no se presentó en término: pasa a EXPIRADO, su
     * pase (si usaba uno) queda CONSUMIDO como sanción y se avisa al paciente. Idempotente:
     * si la reserva ya no está RESERVADO o aún está en plazo, no hace nada. Escribe como
     * proceso del sistema (sin sesión), como exige la auditoría.
     */
    @ActorSistema("EXPIRACION_RESERVAS")
    @Transactional
    public void expirarReservaPorInasistencia(Long reservaId) {
        ReservaOrden reserva = reservaRepository.bloquearReservaParaExpiracion(reservaId).orElse(null);
        if (reserva == null || reserva.getEstado() != EstadoReserva.RESERVADO
                || !plazoVencido(reserva, LocalDate.now(reloj), LocalTime.now(reloj))) {
            return;
        }

        boolean paseConsumido = false;
        if (reserva.getPase() != null) {
            Pase pase = paseRepository.bloquearPorId(reserva.getPase().getId()).orElse(null);
            if (pase != null && (pase.getEstado() == EstadoPase.EN_USO
                    || pase.getEstado() == EstadoPase.HABILITADO)) {
                pase.setEstado(EstadoPase.CONSUMIDO);
                paseRepository.save(pase);
                paseConsumido = true;
            }
        }

        reserva.setEstado(EstadoReserva.EXPIRADO);
        reservaRepository.saveAndFlush(reserva);
        notificacionService.notificarSancionPorInasistencia(reserva, paseConsumido);
    }

    /**
     * CU 4.3 — busca las reservas pendientes del día para la atención en ventanilla.
     */
    @Transactional(readOnly = true)
    public Page<ReservaParaEmisionDTO> buscarPendientesDeEmision(
            SesionDTO sesion,
            Long identificador,
            String nombre,
            String cedula,
            String medico,
            Pageable pageable
    ) {
        funcionarioDeLaSesion(sesion);
        LocalDate hoy = LocalDate.now(reloj);
        Page<ReservaOrden> pagina = reservaRepository.buscarPendientesDeEmision(
                hoy,
                identificador,
                normalizarFiltro(nombre),
                normalizarFiltro(cedula),
                normalizarFiltro(medico),
                pageable
        );
        List<Usuario> personas = new ArrayList<>();
        for (ReservaOrden reserva : pagina.getContent()) {
            personas.add(reserva.getPaciente());
            personas.add(reserva.getTurno().getMedico());
        }
        FotosDePerfil fotos = FotosDePerfil.firmar(storage, personas);
        return pagina.map(reserva -> convertirReservaParaEmision(reserva, fotos));
    }

    private ReservaParaEmisionDTO convertirReservaParaEmision(ReservaOrden reserva, FotosDePerfil fotos) {
        var paciente = reserva.getPaciente();
        var turno = reserva.getTurno();
        var medico = turno.getMedico();
        var consultorio = turno.getConsultorio();
        return new ReservaParaEmisionDTO(
                reserva.getId(),
                reserva.getNumero(),
                reserva.getFecha(),
                reserva.getHora(),
                paciente.getNombre() + " " + paciente.getApellido(),
                paciente.getDni(),
                turno.getEspecialidad().getNombre(),
                medico.getNombre() + " " + medico.getApellido(),
                "Consultorio " + consultorio.getNumero(),
                reserva.getEstado(),
                fotos.urlDe(paciente),
                fotos.urlDe(medico)
        );
    }

    private String normalizarFiltro(String valor) {
        if (valor == null || valor.isBlank()) return null;
        return valor.trim();
    }

    private Funcionario funcionarioDeLaSesion(SesionDTO sesion) {
        if (sesion == null || sesion.perfil() != Perfil.FUNCIONARIO) {
            throw new AccesoNoAutorizadoException("Solo un funcionario autenticado puede emitir órdenes.");
        }
        Long funcionarioId;
        try {
            funcionarioId = Long.valueOf(sesion.usuarioId());
        } catch (NumberFormatException | NullPointerException exception) {
            throw new AccesoNoAutorizadoException("La sesión no identifica un funcionario válido.");
        }
        Usuario usuario = usuarioRepository.findById(funcionarioId)
                .orElseThrow(() -> new AccesoNoAutorizadoException(
                        "La sesión no identifica un funcionario válido."
                ));
        if (!(usuario instanceof Funcionario funcionario) || !funcionario.isActivo()) {
            throw new AccesoNoAutorizadoException("Solo un funcionario activo puede emitir órdenes.");
        }
        return funcionario;
    }

    /**
     * RF-09 — Cancelar una reserva propia dentro del plazo.
     *
     * @throws CancelacionFueraDePlazoException RN-05 — menos de 48 hs de antelación
     *
     * RN-13: si la reserva usaba pase, se reactiva a HABILITADO sin modificar
     * su fecha de vigencia.
     */
    @Transactional
    public void cancelarReserva(SesionDTO sesion, Long reservaId)
            throws ReservaInexistenteException, CancelacionFueraDePlazoException {
        Paciente paciente = PacienteDeSesion.resolver(sesion, usuarioRepository, "operar sus reservas");
        if (reservaId == null) {
            throw new DatosInvalidosException("El identificador de la reserva es obligatorio.");
        }

        // El filtro por dueño va en la consulta: una reserva ajena se informa como inexistente
        // (no se revela que existe) y sin bloquear filas de otros pacientes.
        ReservaOrden reserva = reservaRepository.bloquearReservaParaCancelacion(reservaId, paciente.getId())
                .orElseThrow(() -> new ReservaInexistenteException("La reserva no existe."));

        // Solo se cancela desde el estado inicial: cualquier otro es terminal.
        if (reserva.getEstado() == EstadoReserva.EXPIRADO) {
            throw new ReservaNoCancelableException(
                    "La reserva expiró por falta de presentación en término y no puede cancelarse.");
        }
        if (reserva.getEstado() != EstadoReserva.RESERVADO) {
            throw new ReservaNoCancelableException(reserva.getEstado() == EstadoReserva.CANCELADO
                    ? "La reserva ya fue cancelada."
                    : reserva.getEstado() == EstadoReserva.EMITIDO
                        ? "La orden ya fue emitida y no puede cancelarse."
                        : "La reserva no puede cancelarse en su estado actual.");
        }

        // RN-05: la consulta empieza en la fecha y hora guardadas en la reserva.
        LocalDateTime inicioConsulta = LocalDateTime.of(reserva.getFecha(), reserva.getHora());
        LocalDateTime ahora = LocalDateTime.now(reloj);
        if (Duration.between(ahora, inicioConsulta).compareTo(ANTELACION_CANCELACION) < 0) {
            throw new CancelacionFueraDePlazoException(
                    "Solo se puede cancelar con al menos 48 horas de antelación a la consulta."
            );
        }

        // RN-13: el pase vuelve a estar habilitado con su vigencia original.
        if (reserva.getPase() != null) {
            Pase pase = paseRepository.bloquearPorId(reserva.getPase().getId())
                    .orElseThrow(() -> new IllegalStateException("El pase de la reserva ya no existe."));
            if (pase.getEstado() == EstadoPase.EN_USO) {
                pase.setEstado(EstadoPase.HABILITADO);
                paseRepository.save(pase);
            }
        }

        reserva.setEstado(EstadoReserva.CANCELADO);
        reservaRepository.saveAndFlush(reserva);
    }

    /**
     * RF-10 — Historial de reservas del paciente: filtros por especialidad y por fecha
     * de la consulta ({@code desde} y {@code hasta}, ambos inclusivos), ordenamiento por
     * fecha y hora y paginación. Incluye las reservas en cualquier estado. Sin
     * {@code orden}, primero las más recientes.
     *
     * @throws DatosInvalidosException {@code desde} es posterior a {@code hasta}
     */
    @Transactional(readOnly = true)
    public Page<ReservaDetalleDTO> listarReservas(SesionDTO sesion, FiltroReservasPaciente filtro,
                                                  Pageable pageable) {
        Paciente paciente = PacienteDeSesion.resolver(sesion, usuarioRepository, "operar sus reservas");
        FiltroReservasPaciente criterios = filtro == null
                ? new FiltroReservasPaciente(null, null, null, null)
                : filtro;
        if (criterios.desde() != null && criterios.hasta() != null
                && criterios.desde().isAfter(criterios.hasta())) {
            throw new DatosInvalidosException("La fecha 'desde' no puede ser posterior a 'hasta'.");
        }
        Sort.Direction direccion = criterios.orden() == DireccionOrden.ASC
                ? Sort.Direction.ASC
                : Sort.Direction.DESC;
        Pageable base = pageable == null ? PageRequest.of(0, 20) : pageable;
        Pageable ordenado = PageRequest.of(
                base.getPageNumber(), base.getPageSize(), Sort.by(direccion, "fecha", "hora", "id")
        );
        Page<ReservaOrden> pagina = reservaRepository.buscarReservasDelPaciente(
                paciente.getId(), criterios.especialidadId(), criterios.desde(), criterios.hasta(), ordenado
        );
        FotosDePerfil fotos = FotosDePerfil.firmar(
                storage, pagina.getContent().stream().map(reserva -> reserva.getTurno().getMedico()).toList());
        return pagina.map(reserva -> convertirDetalle(reserva, fotos));
    }

    /**
     * RF-11 — Detalle de una reserva propia.
     *
     * @throws ReservaInexistenteException la reserva no existe o es de otro paciente
     *         (no se distingue, para no revelar reservas ajenas)
     * @throws AccesoNoAutorizadoException la sesión no es de un paciente activo
     */
    @Transactional(readOnly = true)
    public ReservaDetalleDTO obtenerReserva(SesionDTO sesion, Long reservaId)
            throws ReservaInexistenteException, AccesoNoAutorizadoException {
        Paciente paciente = PacienteDeSesion.resolver(sesion, usuarioRepository, "operar sus reservas");
        if (reservaId == null) {
            throw new DatosInvalidosException("El identificador de la reserva es obligatorio.");
        }
        ReservaOrden reserva = reservaRepository.buscarDetalleDelPaciente(reservaId, paciente.getId())
                .orElseThrow(() -> new ReservaInexistenteException("La reserva no existe."));
        return convertirDetalle(reserva, FotosDePerfil.firmar(storage, List.of(reserva.getTurno().getMedico())));
    }

    private ReservaDetalleDTO convertirDetalle(ReservaOrden reserva, FotosDePerfil fotos) {
        TurnoSemanal turno = reserva.getTurno();
        Medico medico = turno.getMedico();
        Especialidad especialidad = turno.getEspecialidad();
        Consultorio consultorio = turno.getConsultorio();
        Pase pase = reserva.getPase();
        return new ReservaDetalleDTO(
                reserva.getId(),
                reserva.getEstado(),
                reserva.getFecha(),
                reserva.getHora(),
                reserva.getNumero(),
                turno.getId(),
                new ReservaDetalleDTO.MedicoResumen(medico.getId(), medico.getNombre(), medico.getApellido(),
                        fotos.urlDe(medico)),
                new EspecialidadDTO(especialidad.getId(), especialidad.getNombre(),
                        especialidad.getDescripcion(), especialidad.isRequierePase()),
                new ConsultorioDTO(consultorio.getId(), consultorio.getNumero(), consultorio.getPiso(),
                        consultorio.getUbicacion()),
                // una reserva cancelada ya liberó su pase (RN-13): no se informa como usado
                pase == null || reserva.getEstado() == EstadoReserva.CANCELADO
                        ? null
                        : new ReservaDetalleDTO.PaseResumen(pase.getId(), pase.getFechaValidez())
        );
    }

    /**
     * RF-17 — CU 5.2 Otorgar Pase (crítico): otorga un pase a otra especialidad
     * o renueva el de la propia. Si el paciente ya tiene un pase habilitado y
     * vigente para esa especialidad se renueva (nueva fecha de vencimiento) en
     * lugar de crear un segundo; si no, se crea uno anclado a la consulta más
     * reciente del paciente con el médico que aún no originó un pase.
     *
     * @throws VigenciaPaseInvalidaException RN-01 — vigencia obligatoria, de 1 a 12 meses
     * @throws PacienteInexistenteException  Flujo Alt. 2 — cédula sin paciente asociado
     * @throws DatosInvalidosException       Flujo Alt. 1 — datos faltantes o especialidad inexistente
     * @throws ConsultaInexistenteException  el paciente no tiene consulta con el médico para anclar el pase
     */
    @Transactional
    public PaseDTO otorgarPase(SesionDTO sesion, OtorgarPaseRequest request)
            throws DatosInvalidosException, PacienteInexistenteException,
                   EspecialidadInexistenteException, VigenciaPaseInvalidaException {
        Medico medico = medicoDeLaSesion(sesion);
        if (request == null || request.cedulaPaciente() == null || request.cedulaPaciente().isBlank()
                || request.especialidadId() == null) {
            throw new DatosInvalidosException("La cédula del paciente y la especialidad son obligatorias.");
        }

        Paciente paciente = usuarioRepository.bloquearPacientePorCi(request.cedulaPaciente().trim())
                .filter(Paciente::isActivo)
                .orElseThrow(() -> new PacienteInexistenteException(
                        "No se pudo validar la cédula de identidad del paciente."
                ));
        Especialidad especialidad = especialidadRepository.findById(request.especialidadId())
                .orElseThrow(() -> new DatosInvalidosException("La especialidad indicada no existe."));
        LocalDate hoy = LocalDate.now(reloj);
        LocalDate vencimiento = OtorgadorDePases.calcularVencimiento(request.mesesVigencia(), hoy);

        Pase pase = paseRepository.buscarPaseHabilitado(paciente.getId(), especialidad.getId(), hoy)
                .orElse(null);
        if (pase == null) {
            Consulta consulta = consultaRepository
                    .buscarSinPaseDelMedico(paciente.getId(), medico.getId(), PageRequest.of(0, 1))
                    .stream().findFirst()
                    .orElseThrow(() -> new ConsultaInexistenteException(
                            "Para otorgar un pase el paciente debe tener una consulta registrada con usted."
                    ));
            if (!OtorgadorDePases.admitePases(consulta.getReserva().getFecha(), hoy)) {
                throw new PaseFueraDePlazoException("Solo se pueden otorgar pases hasta "
                        + OtorgadorDePases.DIAS_PARA_OTORGAR_PASES + " días después de la consulta.");
            }
            pase = new Pase();
            pase.setPaciente(paciente);
            pase.setEspecialidad(especialidad);
            pase.setConsulta(consulta);
            pase.setEstado(EstadoPase.HABILITADO);
        }
        pase.setFechaValidez(vencimiento);
        Pase guardado = paseRepository.save(pase);

        notificacionService.notificarPaseOtorgado(paciente.getId(), guardado.getId());
        return new PaseDTO(guardado.getId(), paciente.getId(), especialidad.getId(),
                guardado.getFechaValidez(), guardado.getEstado());
    }

    /**
     * Pases del paciente de la sesión, para que sepa con cuáles puede reservar
     * (RN-02). Orden: primero los que sirven hoy (el que vence antes primero),
     * después los que están en uso por una reserva, los vencidos y por último
     * los ya consumidos (estos dos, del más reciente al más viejo).
     *
     * @throws org.springframework.security.access.AccessDeniedException la sesión no es de un paciente
     * @throws AccesoNoAutorizadoException el paciente no existe o no está activo
     */
    @Transactional(readOnly = true)
    public List<PasePacienteDTO> listarPasesDelPaciente(SesionDTO sesion) {
        Paciente paciente = PacienteDeSesion.resolver(sesion, usuarioRepository, "consultar sus pases");
        LocalDate hoy = LocalDate.now(reloj);
        return paseRepository.buscarDelPaciente(paciente.getId()).stream()
                .map(pase -> convertirPaseDelPaciente(pase, hoy))
                .sorted(Comparator
                        .comparingInt(ReservaService::grupoDelPase)
                        .thenComparing((a, b) -> grupoDelPase(a) == 0
                                ? a.fechaVencimiento().compareTo(b.fechaVencimiento())
                                : b.fechaVencimiento().compareTo(a.fechaVencimiento()))
                        .thenComparing(PasePacienteDTO::id))
                .toList();
    }

    /** 0 vigente, 1 en uso, 2 vencido, 3 consumido (orden de la lista). */
    private static int grupoDelPase(PasePacienteDTO pase) {
        return switch (pase.estado()) {
            case HABILITADO -> pase.vigente() ? 0 : 2;
            case EN_USO -> 1;
            case CONSUMIDO -> 3;
        };
    }

    private static PasePacienteDTO convertirPaseDelPaciente(Pase pase, LocalDate hoy) {
        Especialidad especialidad = pase.getEspecialidad();
        boolean vigente = pase.getEstado() == EstadoPase.HABILITADO
                && !pase.getFechaValidez().isBefore(hoy);
        return new PasePacienteDTO(
                pase.getId(),
                new EspecialidadDTO(especialidad.getId(), especialidad.getNombre(),
                        especialidad.getDescripcion(), especialidad.isRequierePase()),
                pase.getFechaValidez(),
                pase.getEstado(),
                vigente,
                medicoQueOtorgo(pase)
        );
    }

    /** El médico de la consulta que originó el pase; {@code null} si falta algún eslabón. */
    private static String medicoQueOtorgo(Pase pase) {
        Consulta consulta = pase.getConsulta();
        if (consulta == null || consulta.getReserva() == null || consulta.getReserva().getTurno() == null) {
            return null;
        }
        Medico medico = consulta.getReserva().getTurno().getMedico();
        if (medico == null) {
            return null;
        }
        String nombre = ((medico.getNombre() == null ? "" : medico.getNombre()) + " "
                + (medico.getApellido() == null ? "" : medico.getApellido())).trim();
        return nombre.isEmpty() ? null : nombre;
    }

    private Medico medicoDeLaSesion(SesionDTO sesion) {
        if (sesion == null || sesion.perfil() != Perfil.MEDICO) {
            throw new AccesoNoAutorizadoException("Solo un médico autenticado puede otorgar pases.");
        }
        Long medicoId;
        try {
            medicoId = Long.valueOf(sesion.usuarioId());
        } catch (NumberFormatException exception) {
            throw new AccesoNoAutorizadoException("La sesión no identifica un médico válido.");
        }
        Usuario usuario = usuarioRepository.findById(medicoId)
                .orElseThrow(() -> new AccesoNoAutorizadoException("La sesión no identifica un médico válido."));
        if (!(usuario instanceof Medico medico) || !medico.isActivo()) {
            throw new AccesoNoAutorizadoException("La sesión no corresponde a un médico activo.");
        }
        return medico;
    }

}
