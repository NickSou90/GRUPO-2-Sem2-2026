package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.FiltroReservasPaciente;
import com.grupo2_sem2_2026.medisync.dto.OrdenDTO;
import com.grupo2_sem2_2026.medisync.dto.OtorgarPaseRequest;
import com.grupo2_sem2_2026.medisync.dto.PaseDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservaDTO;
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
import com.grupo2_sem2_2026.medisync.exception.PresentacionFueraDePlazoException;
import com.grupo2_sem2_2026.medisync.exception.ReservaNoPermitidaException;
import com.grupo2_sem2_2026.medisync.exception.ReservaInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.TurnoInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.VigenciaPaseInvalidaException;
import com.grupo2_sem2_2026.medisync.model.Consulta;
import com.grupo2_sem2_2026.medisync.model.DiaSemana;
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
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.Duration;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.ZoneId;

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

    /** Reloj de "ahora" en Montevideo; reemplazable solo desde los tests. */
    private Clock reloj = Clock.system(ZONA_MONTEVIDEO);

    /** RN-06: anticipación mínima con la que el paciente debe presentarse en ventanilla. */
    private static final Duration ANTICIPACION_PRESENTACION = Duration.ofMinutes(15);

    public ReservaService(
            UsuarioRepository usuarioRepository,
            ReservaRepository reservaRepository,
            PaseRepository paseRepository,
            EspecialidadRepository especialidadRepository,
            ConsultaRepository consultaRepository,
            NotificacionService notificacionService,
            PdfGenerator pdfGenerator
    ) {
        this.usuarioRepository = usuarioRepository;
        this.reservaRepository = reservaRepository;
        this.paseRepository = paseRepository;
        this.especialidadRepository = especialidadRepository;
        this.consultaRepository = consultaRepository;
        this.notificacionService = notificacionService;
        this.pdfGenerator = pdfGenerator;
    }

    /**
     * RF-08 — CU 2.2 Reservar Orden (crítico): registra la reserva en el turno,
     * asigna el número de orden. El paciente sale de la sesión autenticada
     * (RN-08) y el médico queda implícito en el turno.
     *
     * @throws ReservaNoPermitidaException    RN-08 — cuenta Médico no puede reservar
     * @throws CapacidadTurnoAgotadaException RN-04 — máximo de números alcanzado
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
        if (request == null || request.turnoId() == null || request.fecha() == null) {
            throw new DatosInvalidosException("El turno y la fecha son obligatorios.");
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
        validarDisponibilidad(turno, request.fecha());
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

        int numero = reservaRepository.obtenerUltimoNumero(turno.getId(), request.fecha()) + 1;
        ReservaOrden reserva = new ReservaOrden();
        reserva.setFecha(request.fecha());
        reserva.setHora(turno.getHoraInicio());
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

    private void validarDisponibilidad(TurnoSemanal turno, LocalDate fecha) {
        LocalDate hoy = LocalDate.now(reloj);
        // RN-06: para el turno de hoy solo se reserva si todavía se llega a ventanilla
        // con la anticipación mínima; después la orden ya no podría emitirse.
        if (fecha.equals(hoy) && !LocalTime.now(reloj)
                .isBefore(turno.getHoraInicio().minus(ANTICIPACION_PRESENTACION))) {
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
        if (reserva.getEstado() != EstadoReserva.RESERVADO) {
            throw new ReservaNoPermitidaException("La orden ya fue emitida o la reserva fue cancelada.");
        }
        TurnoSemanal turno = reserva.getTurno();
        if (turno == null || turno.getHoraInicio() == null || turno.getMedico() == null
                || turno.getEspecialidad() == null) {
            throw new ReservaNoPermitidaException("La reserva no tiene un turno válido para emitir la orden.");
        }
        if (LocalTime.now(reloj).isAfter(turno.getHoraInicio().minus(ANTICIPACION_PRESENTACION))) {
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
        return reservaRepository.buscarPendientesDeEmision(
                hoy,
                identificador,
                normalizarFiltro(nombre),
                normalizarFiltro(cedula),
                normalizarFiltro(medico),
                pageable
        ).map(this::convertirReservaParaEmision);
    }

    private ReservaParaEmisionDTO convertirReservaParaEmision(ReservaOrden reserva) {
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
                reserva.getEstado()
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
    public void cancelarReserva(SesionDTO sesion, Long reservaId)
            throws ReservaInexistenteException, CancelacionFueraDePlazoException {
        throw new UnsupportedOperationException("Sprint 1 — RF-09");
    }

    /** RF-10 — Historial de reservas del paciente: filtros por especialidad y fecha,
     *  ordenamiento y paginación. */
    public Page<ReservaDTO> listarReservas(SesionDTO sesion, FiltroReservasPaciente filtro, Pageable pageable) {
        throw new UnsupportedOperationException("Sprint 1 — RF-10");
    }

    /**
     * RF-11 — Detalle de una reserva propia.
     *
     * @throws AccesoNoAutorizadoException la reserva no pertenece al paciente
     */
    public ReservaDTO obtenerReserva(SesionDTO sesion, Long reservaId)
            throws ReservaInexistenteException, AccesoNoAutorizadoException {
        throw new UnsupportedOperationException("Sprint 1 — RF-11");
    }

    /** RN-01: vigencia máxima de un pase. */
    private static final int VIGENCIA_MAXIMA_PASE_DIAS = 365;

    /**
     * RF-17 — CU 5.2 Otorgar Pase (crítico): otorga un pase a otra especialidad
     * o renueva el de la propia. Si el paciente ya tiene un pase habilitado y
     * vigente para esa especialidad se renueva (nueva fecha de vencimiento) en
     * lugar de crear un segundo; si no, se crea uno anclado a la consulta más
     * reciente del paciente con el médico que aún no originó un pase.
     *
     * @throws VigenciaPaseInvalidaException RN-01 — vencimiento obligatorio, máx. 365 días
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
        validarVencimiento(request.fechaVencimiento(), hoy);

        Pase pase = paseRepository.buscarPaseHabilitado(paciente.getId(), especialidad.getId(), hoy)
                .orElse(null);
        if (pase == null) {
            Consulta consulta = consultaRepository
                    .buscarSinPaseDelMedico(paciente.getId(), medico.getId(), PageRequest.of(0, 1))
                    .stream().findFirst()
                    .orElseThrow(() -> new ConsultaInexistenteException(
                            "Para otorgar un pase el paciente debe tener una consulta registrada con usted."
                    ));
            pase = new Pase();
            pase.setPaciente(paciente);
            pase.setEspecialidad(especialidad);
            pase.setConsulta(consulta);
            pase.setEstado(EstadoPase.HABILITADO);
        }
        pase.setFechaValidez(request.fechaVencimiento());
        Pase guardado = paseRepository.save(pase);

        notificacionService.notificarPaseOtorgado(paciente.getId(), guardado.getId());
        return new PaseDTO(guardado.getId(), paciente.getId(), especialidad.getId(),
                guardado.getFechaValidez(), guardado.getEstado());
    }

    /** RN-01: la fecha es obligatoria, no puede ser pasada ni superar los 365 días desde hoy. */
    private void validarVencimiento(LocalDate fechaVencimiento, LocalDate hoy) {
        if (fechaVencimiento == null) {
            throw new VigenciaPaseInvalidaException("La fecha de vencimiento del pase es obligatoria.");
        }
        if (fechaVencimiento.isBefore(hoy)) {
            throw new VigenciaPaseInvalidaException("La fecha de vencimiento no puede ser anterior a hoy.");
        }
        if (fechaVencimiento.isAfter(hoy.plusDays(VIGENCIA_MAXIMA_PASE_DIAS))) {
            throw new VigenciaPaseInvalidaException(
                    "La fecha de vencimiento no puede superar los " + VIGENCIA_MAXIMA_PASE_DIAS + " días."
            );
        }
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
