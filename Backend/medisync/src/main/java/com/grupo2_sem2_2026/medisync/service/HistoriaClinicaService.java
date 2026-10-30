package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.ConsultaDTO;
import com.grupo2_sem2_2026.medisync.dto.ConsultaDetalleDTO;
import com.grupo2_sem2_2026.medisync.dto.EspecialidadDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservaDetalleDTO;
import com.grupo2_sem2_2026.medisync.dto.ConsultaResumenDTO;
import com.grupo2_sem2_2026.medisync.dto.FiltroHistoriaClinica;
import com.grupo2_sem2_2026.medisync.dto.RegistrarConsultaRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.ConsultaInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.ConsultaYaRealizadaException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.PacienteInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.ReservaInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.ReservaNoPermitidaException;
import com.grupo2_sem2_2026.medisync.model.Consulta;
import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.EstadoReserva;
import com.grupo2_sem2_2026.medisync.model.Medico;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.model.Usuario;
import com.grupo2_sem2_2026.medisync.repository.ConsultaRepository;
import com.grupo2_sem2_2026.medisync.repository.ReservaRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.LocalDate;
import java.time.ZoneId;

/**
 * Historia clínica y consultas médicas (RF-12, RF-13, RF-15, RF-16): registro y
 * consulta. Control de acceso por pertenencia del dato (no solo por rol): el
 * paciente accede a su propia historia; el médico, a los pacientes que atiende.
 */
@Service
public class HistoriaClinicaService {

    private static final ZoneId ZONA_MONTEVIDEO = ZoneId.of("America/Montevideo");

    /** Largo máximo de cada campo de texto clínico (evita cuerpos desmedidos). */
    private static final int LARGO_MAXIMO_TEXTO = 5000;

    private final UsuarioRepository usuarioRepository;
    private final ReservaRepository reservaRepository;
    private final ConsultaRepository consultaRepository;
    private final NotificacionService notificacionService;

    /** Reloj de "ahora" en Montevideo; reemplazable solo desde los tests. */
    private Clock reloj = Clock.system(ZONA_MONTEVIDEO);

    public HistoriaClinicaService(
            UsuarioRepository usuarioRepository,
            ReservaRepository reservaRepository,
            ConsultaRepository consultaRepository,
            NotificacionService notificacionService
    ) {
        this.usuarioRepository = usuarioRepository;
        this.reservaRepository = reservaRepository;
        this.consultaRepository = consultaRepository;
        this.notificacionService = notificacionService;
    }

    void setReloj(Clock reloj) {
        this.reloj = reloj;
    }

    /**
     * RF-16 — CU 5.1 Registrar datos de consulta médica (crítico, sprint 2):
     * guarda la consulta anclada a la reserva del request (idReserva) y dispara
     * la notificación de disponibilidad (3 canales, vía NotificacionService).
     *
     * @throws AccesoNoAutorizadoException el médico del token no es el de la reserva
     * @throws PacienteInexistenteException Flujo Alt. 2 — cédula sin paciente asociado
     * @throws DatosInvalidosException      Flujo Alt. 1 — datos faltantes o reserva de otro paciente
     * @throws ReservaInexistenteException  la reserva indicada no existe
     * @throws ReservaNoPermitidaException  la orden de la reserva no fue emitida o es de una fecha futura
     * @throws ConsultaYaRealizadaException la reserva ya tiene su consulta registrada
     */
    @Transactional
    public ConsultaDTO registrarConsulta(SesionDTO sesion, RegistrarConsultaRequest request)
            throws DatosInvalidosException, PacienteInexistenteException, AccesoNoAutorizadoException {
        Medico medico = medicoDeLaSesion(sesion);
        validarDatos(request);

        Paciente paciente = usuarioRepository.buscarPacientePorCi(request.cedulaPaciente().trim())
                .filter(Paciente::isActivo)
                .orElseThrow(() -> new PacienteInexistenteException(
                        "No se pudo validar la cédula de identidad del paciente."
                ));

        ReservaOrden reserva = reservaRepository.bloquearReservaParaConsulta(request.idReserva())
                .orElseThrow(() -> new ReservaInexistenteException("La reserva indicada no existe."));
        if (!reserva.getTurno().getMedico().getId().equals(medico.getId())) {
            throw new AccesoNoAutorizadoException("La reserva no corresponde a un turno del médico autenticado.");
        }
        if (!reserva.getPaciente().getId().equals(paciente.getId())) {
            throw new DatosInvalidosException("La reserva no corresponde al paciente indicado.");
        }
        if (reserva.getEstado() != EstadoReserva.EMITIDO) {
            throw new ReservaNoPermitidaException(
                    "Solo se registra la consulta de una reserva con la orden emitida en ventanilla."
            );
        }
        if (reserva.getFecha().isAfter(LocalDate.now(reloj))) {
            throw new ReservaNoPermitidaException("La consulta de esa reserva todavía no se realizó.");
        }
        if (consultaRepository.existsByReservaId(reserva.getId())) {
            throw new ConsultaYaRealizadaException("La reserva ya tiene una consulta registrada.");
        }

        Consulta consulta = new Consulta();
        consulta.setReserva(reserva);
        consulta.setMotivo(request.motivoConsulta().trim());
        consulta.setDiagnostico(request.diagnostico().trim());
        consulta.setTratamiento(request.tratamientoIndicado().trim());
        consulta.setInstruccionesSeguimiento(request.instruccionesSeguimiento().trim());
        consulta.setOtrosDatos(vacioANull(request.otrosDatos()));
        Consulta guardada = consultaRepository.save(consulta);

        notificacionService.notificarConsultaDisponible(paciente.getId(), guardada.getId());
        return convertirConsulta(guardada, paciente, medico, reserva);
    }

    private Medico medicoDeLaSesion(SesionDTO sesion) {
        if (sesion == null || sesion.perfil() != Perfil.MEDICO) {
            throw new AccesoNoAutorizadoException("Solo un médico autenticado puede registrar consultas.");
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

    private void validarDatos(RegistrarConsultaRequest request) {
        if (request == null || estaVacio(request.cedulaPaciente()) || request.idReserva() == null
                || estaVacio(request.motivoConsulta()) || estaVacio(request.diagnostico())
                || estaVacio(request.tratamientoIndicado()) || estaVacio(request.instruccionesSeguimiento())) {
            throw new DatosInvalidosException(
                    "La cédula, la reserva, el motivo, el diagnóstico, el tratamiento y las instrucciones de seguimiento son obligatorios."
            );
        }
        if (excede(request.motivoConsulta()) || excede(request.diagnostico())
                || excede(request.tratamientoIndicado()) || excede(request.instruccionesSeguimiento())
                || excede(request.otrosDatos())) {
            throw new DatosInvalidosException(
                    "Cada campo de la consulta admite como máximo " + LARGO_MAXIMO_TEXTO + " caracteres."
            );
        }
    }

    private static boolean excede(String texto) {
        return texto != null && texto.length() > LARGO_MAXIMO_TEXTO;
    }

    private static boolean estaVacio(String texto) {
        return texto == null || texto.isBlank();
    }

    private static String vacioANull(String texto) {
        return estaVacio(texto) ? null : texto.trim();
    }

    private ConsultaDTO convertirConsulta(Consulta consulta, Paciente paciente, Medico medico, ReservaOrden reserva) {
        return new ConsultaDTO(
                consulta.getId(),
                paciente.getId(),
                medico.getId(),
                reserva.getTurno().getEspecialidad().getId(),
                reserva.getFecha(),
                consulta.getMotivo(),
                consulta.getDiagnostico(),
                consulta.getTratamiento(),
                consulta.getInstruccionesSeguimiento(),
                consulta.getOtrosDatos(),
                true
        );
    }

    /**
     * RF-15 — Marcar una consulta como realizada al finalizar la atención.
     *
     * @throws ConsultaYaRealizadaException si ya estaba marcada
     */
    public ConsultaDTO marcarConsultaRealizada(SesionDTO sesion, Long consultaId)
            throws ConsultaInexistenteException, AccesoNoAutorizadoException, ConsultaYaRealizadaException {
        throw new UnsupportedOperationException("Sprint 1 — RF-15");
    }

    /**
     * RF-12 — Historia clínica del paciente autenticado: sus consultas, con filtros por
     * especialidad y por fecha de la consulta ({@code desde} y {@code hasta}, ambos
     * inclusivos), ordenamiento por fecha y paginación. Sin {@code orden}, primero las
     * más recientes. El paciente sale siempre de la sesión: el {@code pacienteId} del
     * filtro (reservado a la consulta del médico) se ignora.
     *
     * @throws AccessDeniedException   el perfil de la sesión no es paciente
     * @throws DatosInvalidosException {@code desde} es posterior a {@code hasta}
     */
    @Transactional(readOnly = true)
    public Page<ConsultaResumenDTO> listarHistoriaClinica(SesionDTO sesion, FiltroHistoriaClinica filtro,
                                                          Pageable pageable)
            throws AccesoNoAutorizadoException {
        Paciente paciente = PacienteDeSesion.resolver(sesion, usuarioRepository, "consultar su historia clínica");
        FiltroHistoriaClinica criterios = filtro == null
                ? new FiltroHistoriaClinica(null, null, null, null, null)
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
                base.getPageNumber(), base.getPageSize(),
                Sort.by(direccion, "reserva.fecha", "reserva.hora", "id")
        );
        return consultaRepository.buscarHistoriaDelPaciente(
                paciente.getId(), criterios.especialidadId(), criterios.desde(), criterios.hasta(), ordenado
        ).map(this::convertirResumen);
    }

    private ConsultaResumenDTO convertirResumen(Consulta consulta) {
        ReservaOrden reserva = consulta.getReserva();
        Medico medico = reserva.getTurno().getMedico();
        return new ConsultaResumenDTO(
                consulta.getId(),
                reserva.getFecha(),
                medico.getNombre() + " " + medico.getApellido(),
                reserva.getTurno().getEspecialidad().getNombre(),
                consulta.getDiagnostico()
        );
    }

    /**
     * RF-13 — Detalle completo de una consulta de la historia clínica del paciente.
     *
     * @throws ConsultaInexistenteException la consulta no existe o es de otro paciente
     *         (no se distingue, para no revelar consultas ajenas)
     * @throws AccessDeniedException        el perfil de la sesión no es paciente
     */
    @Transactional(readOnly = true)
    public ConsultaDetalleDTO obtenerDetalleConsulta(SesionDTO sesion, Long consultaId)
            throws ConsultaInexistenteException, AccesoNoAutorizadoException {
        Paciente paciente = PacienteDeSesion.resolver(sesion, usuarioRepository, "consultar su historia clínica");
        if (consultaId == null) {
            throw new DatosInvalidosException("El identificador de la consulta es obligatorio.");
        }
        Consulta consulta = consultaRepository.buscarDetalleDelPaciente(consultaId, paciente.getId())
                .orElseThrow(() -> new ConsultaInexistenteException("La consulta no existe."));
        ReservaOrden reserva = consulta.getReserva();
        Medico medico = reserva.getTurno().getMedico();
        Especialidad especialidad = reserva.getTurno().getEspecialidad();
        return new ConsultaDetalleDTO(
                consulta.getId(),
                reserva.getId(),
                reserva.getFecha(),
                new ReservaDetalleDTO.MedicoResumen(medico.getId(), medico.getNombre(), medico.getApellido()),
                new EspecialidadDTO(especialidad.getId(), especialidad.getNombre(),
                        especialidad.getDescripcion(), especialidad.isRequierePase()),
                consulta.getMotivo(),
                consulta.getDiagnostico(),
                consulta.getTratamiento(),
                consulta.getInstruccionesSeguimiento(),
                consulta.getOtrosDatos()
        );
    }
}
