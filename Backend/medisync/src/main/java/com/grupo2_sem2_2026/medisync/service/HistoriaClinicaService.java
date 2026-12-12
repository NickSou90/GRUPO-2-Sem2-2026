package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.AgregarPasesRequest;
import com.grupo2_sem2_2026.medisync.dto.AntecedentesPacienteDTO;
import com.grupo2_sem2_2026.medisync.dto.CambiosAntecedentesRequest;
import com.grupo2_sem2_2026.medisync.dto.ConsultaDTO;
import com.grupo2_sem2_2026.medisync.dto.ConsultaDetalleDTO;
import com.grupo2_sem2_2026.medisync.dto.ConsultaRealizadaDTO;
import com.grupo2_sem2_2026.medisync.dto.PaseDeConsultaDTO;
import com.grupo2_sem2_2026.medisync.dto.PaseSolicitadoRequest;
import com.grupo2_sem2_2026.medisync.exception.VigenciaPaseInvalidaException;
import com.grupo2_sem2_2026.medisync.repository.PaseRepository;
import com.grupo2_sem2_2026.medisync.dto.EspecialidadDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservaDetalleDTO;
import com.grupo2_sem2_2026.medisync.dto.ConsultaResumenDTO;
import com.grupo2_sem2_2026.medisync.dto.FiltroHistoriaClinica;
import com.grupo2_sem2_2026.medisync.dto.RegistrarConsultaRequest;
import com.grupo2_sem2_2026.medisync.dto.ReservaParaConsultaDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.ConsultaInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.ConsultaYaRealizadaException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.PacienteInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.ReservaInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.ReservaNoPermitidaException;
import com.grupo2_sem2_2026.medisync.integration.SupabaseStorageIntegration;
import com.grupo2_sem2_2026.medisync.model.AntecedentePaciente;
import com.grupo2_sem2_2026.medisync.model.Consulta;
import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.EstadoReserva;
import com.grupo2_sem2_2026.medisync.model.Medico;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.model.TipoAntecedente;
import com.grupo2_sem2_2026.medisync.model.Usuario;
import com.grupo2_sem2_2026.medisync.repository.AntecedentePacienteRepository;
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
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Optional;

/**
 * Historia clínica y consultas médicas (RF-12 a RF-16): registro y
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
    private final SupabaseStorageIntegration storage;
    private final PaseRepository paseRepository;
    private final OtorgadorDePases otorgadorDePases;
    private final AntecedentePacienteRepository antecedenteRepository;

    /** Reloj de "ahora" en Montevideo; reemplazable solo desde los tests. */
    private Clock reloj = Clock.system(ZONA_MONTEVIDEO);

    public HistoriaClinicaService(
            UsuarioRepository usuarioRepository,
            ReservaRepository reservaRepository,
            ConsultaRepository consultaRepository,
            NotificacionService notificacionService,
            SupabaseStorageIntegration storage,
            PaseRepository paseRepository,
            OtorgadorDePases otorgadorDePases,
            AntecedentePacienteRepository antecedenteRepository
    ) {
        this.usuarioRepository = usuarioRepository;
        this.reservaRepository = reservaRepository;
        this.consultaRepository = consultaRepository;
        this.notificacionService = notificacionService;
        this.storage = storage;
        this.paseRepository = paseRepository;
        this.otorgadorDePases = otorgadorDePases;
        this.antecedenteRepository = antecedenteRepository;
    }

    void setReloj(Clock reloj) {
        this.reloj = reloj;
    }

    /**
     * RF-16 — CU 5.1 Registrar datos de consulta médica (crítico, sprint 2):
     * guarda la consulta anclada a la reserva del request (idReserva) y dispara
     * la notificación de disponibilidad (3 canales, vía NotificacionService). Si el request
     * trae pases, se otorgan en la misma transacción, anclados a la consulta (ver
     * {@link OtorgadorDePases#otorgar}): si alguno es inválido no se guarda nada. Los
     * cambios en las enfermedades y alergias del paciente también se aplican en esta
     * transacción: sin consulta registrada no cambian.
     *
     * @throws AccesoNoAutorizadoException el médico del token no es el de la reserva
     * @throws VigenciaPaseInvalidaException algún pase tiene una vigencia inválida (RN-01)
     * @throws PacienteInexistenteException Flujo Alt. 2 — cédula sin paciente asociado
     * @throws DatosInvalidosException      Flujo Alt. 1 — datos faltantes o reserva de otro paciente
     * @throws ReservaInexistenteException  la reserva indicada no existe
     * @throws ReservaNoPermitidaException  la orden de la reserva no fue emitida o la reserva no es de hoy
     * @throws ConsultaYaRealizadaException la reserva ya tiene su consulta registrada
     */
    @Transactional
    public ConsultaDTO registrarConsulta(SesionDTO sesion, RegistrarConsultaRequest request)
            throws DatosInvalidosException, PacienteInexistenteException, AccesoNoAutorizadoException {
        Medico medico = medicoDeLaSesion(sesion);
        validarDatos(request);

        List<PaseSolicitadoRequest> pases = request.pases() == null ? List.of() : request.pases();
        String cedula = request.cedulaPaciente().trim();
        // Con pases se bloquea al paciente, igual que en POST /api/pases: serializa
        // otorgamientos simultáneos (la renovación busca su pase habilitado).
        Paciente paciente = (pases.isEmpty()
                ? usuarioRepository.buscarPacientePorCi(cedula)
                : usuarioRepository.bloquearPacientePorCi(cedula))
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
        LocalDate hoy = LocalDate.now(reloj);
        if (reserva.getFecha().isAfter(hoy)) {
            throw new ReservaNoPermitidaException("La consulta de esa reserva todavía no se realizó.");
        }
        if (reserva.getFecha().isBefore(hoy)) {
            throw new ReservaNoPermitidaException(
                    "La consulta solo se puede registrar el mismo día de la reserva.");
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
        aplicarCambiosAntecedentes(paciente, request.enfermedades(), request.alergias());

        notificacionService.notificarConsultaDisponible(paciente.getId(), guardada.getId());
        if (!pases.isEmpty()) {
            otorgadorDePases.otorgar(guardada, paciente, pases, LocalDate.now(reloj));
        }
        return convertirConsulta(guardada, paciente, medico, reserva);
    }

    /**
     * CU 5.2 — «Otorgar pase»: consultas registradas por el médico autenticado.
     * {@code paciente} filtra por nombre o cédula y {@code dia}, por la fecha de la consulta;
     * en {@code null} o vacíos no filtran. El orden es el del {@link Pageable}; si no trae
     * ninguno, de la más reciente a la más vieja.
     *
     * @throws AccesoNoAutorizadoException la sesión no es de un médico activo
     */
    @Transactional(readOnly = true)
    public Page<ConsultaRealizadaDTO> listarConsultasRealizadas(SesionDTO sesion, String paciente, LocalDate dia,
                                                               Pageable pageable) {
        Medico medico = medicoDeLaSesion(sesion);
        Pageable base = pageable == null ? PageRequest.of(0, 20) : pageable;
        Sort orden = base.getSort().isSorted()
                ? base.getSort()
                : Sort.by(Sort.Direction.DESC, "reserva.fecha", "reserva.hora", "id");
        Pageable ordenado = PageRequest.of(base.getPageNumber(), base.getPageSize(), orden);
        Page<Consulta> pagina = consultaRepository.buscarRealizadasDelMedico(medico.getId(), paciente, dia, ordenado);
        Map<Long, Long> cantidadPases = new HashMap<>();
        if (!pagina.isEmpty()) {
            for (Object[] fila : paseRepository.contarPorConsulta(
                    pagina.getContent().stream().map(Consulta::getId).toList())) {
                cantidadPases.put((Long) fila[0], ((Number) fila[1]).longValue());
            }
        }
        FotosDePerfil fotos = FotosDePerfil.firmar(
                storage, pagina.getContent().stream().map(c -> c.getReserva().getPaciente()).toList());
        LocalDate hoy = LocalDate.now(reloj);
        return pagina.map(consulta -> {
            ReservaOrden reserva = consulta.getReserva();
            Paciente delPaciente = reserva.getPaciente();
            Especialidad especialidad = reserva.getTurno().getEspecialidad();
            return new ConsultaRealizadaDTO(
                    consulta.getId(),
                    reserva.getId(),
                    reserva.getFecha(),
                    reserva.getHora(),
                    delPaciente.getId(),
                    nombreCompleto(delPaciente),
                    delPaciente.getDni(),
                    especialidad.getId(),
                    especialidad.getNombre(),
                    fotos.urlDe(delPaciente),
                    consulta.getMotivo(),
                    consulta.getDiagnostico(),
                    consulta.getTratamiento(),
                    consulta.getInstruccionesSeguimiento(),
                    consulta.getOtrosDatos(),
                    cantidadPases.getOrDefault(consulta.getId(), 0L),
                    OtorgadorDePases.admitePases(reserva.getFecha(), hoy)
            );
        });
    }

    /**
     * CU 5.2 — pases que originó una consulta del médico autenticado.
     *
     * @throws ConsultaInexistenteException la consulta no existe o la registró otro médico
     *         (no se distingue, para no revelar consultas ajenas)
     */
    @Transactional(readOnly = true)
    public List<PaseDeConsultaDTO> listarPasesDeConsulta(SesionDTO sesion, Long consultaId) {
        Consulta consulta = consultaDelMedico(medicoDeLaSesion(sesion), consultaId);
        return pasesDe(consulta);
    }

    /**
     * CU 5.2 — agrega pases a una consulta ya registrada por el médico autenticado, sin tocar
     * sus datos clínicos. Devuelve todos los pases de la consulta.
     *
     * @throws ConsultaInexistenteException  la consulta no existe o la registró otro médico
     * @throws PacienteInexistenteException  el paciente de la consulta ya no está activo
     * @throws DatosInvalidosException       sin pases, o alguno inválido (ver {@link OtorgadorDePases#otorgar})
     * @throws VigenciaPaseInvalidaException algún pase tiene una vigencia inválida (RN-01)
     */
    @Transactional
    public List<PaseDeConsultaDTO> agregarPases(SesionDTO sesion, Long consultaId, AgregarPasesRequest request) {
        Medico medico = medicoDeLaSesion(sesion);
        if (request == null || request.pases() == null || request.pases().isEmpty()) {
            throw new DatosInvalidosException("Agrega al menos un pase.");
        }
        Consulta consulta = consultaDelMedico(medico, consultaId);
        Paciente paciente = usuarioRepository.bloquearPacientePorCi(consulta.getReserva().getPaciente().getDni())
                .filter(Paciente::isActivo)
                .orElseThrow(() -> new PacienteInexistenteException("El paciente de la consulta no está activo."));
        otorgadorDePases.otorgar(consulta, paciente, request.pases(), LocalDate.now(reloj));
        return pasesDe(consulta);
    }

    private Consulta consultaDelMedico(Medico medico, Long consultaId) {
        if (consultaId == null) {
            throw new DatosInvalidosException("El identificador de la consulta es obligatorio.");
        }
        return consultaRepository.buscarDetalle(consultaId)
                .filter(c -> c.getReserva().getTurno().getMedico().getId().equals(medico.getId()))
                .orElseThrow(() -> new ConsultaInexistenteException("La consulta no existe."));
    }

    private List<PaseDeConsultaDTO> pasesDe(Consulta consulta) {
        return paseRepository.buscarDeConsulta(consulta.getId()).stream()
                .map(pase -> OtorgadorDePases.convertir(pase, consulta))
                .toList();
    }

    private static String nombreCompleto(Paciente paciente) {
        return ((paciente.getNombre() == null ? "" : paciente.getNombre()) + " "
                + (paciente.getApellido() == null ? "" : paciente.getApellido())).trim();
    }

    /**
     * CU 5.1 — «Crear consulta»: reservas del médico a las que todavía puede cargarle la
     * consulta (orden emitida, del día de hoy, sin consulta), por hora y número.
     *
     * @throws AccesoNoAutorizadoException la sesión no es de un médico activo
     */
    @Transactional(readOnly = true)
    public List<ReservaParaConsultaDTO> listarReservasParaConsulta(SesionDTO sesion) {
        Medico medico = medicoDeLaSesion(sesion);
        List<ReservaOrden> reservas = reservaRepository.buscarEmitidasSinConsultaDelMedico(
                medico.getId(), LocalDate.now(reloj));
        FotosDePerfil fotos = FotosDePerfil.firmar(
                storage, reservas.stream().map(ReservaOrden::getPaciente).toList());
        return reservas.stream().map(reserva -> {
            Paciente paciente = reserva.getPaciente();
            return new ReservaParaConsultaDTO(
                    reserva.getId(),
                    reserva.getTurno().getId(),
                    reserva.getFecha(),
                    reserva.getHora(),
                    reserva.getNumero(),
                    paciente.getId(),
                    nombreCompleto(paciente),
                    paciente.getDni(),
                    reserva.getTurno().getEspecialidad().getId(),
                    reserva.getTurno().getEspecialidad().getNombre(),
                    "Consultorio " + reserva.getTurno().getConsultorio().getNumero(),
                    fotos.urlDe(paciente)
            );
        }).toList();
    }

    private Medico medicoDeLaSesion(SesionDTO sesion) {
        if (sesion == null || sesion.perfil() != Perfil.MEDICO) {
            throw new AccesoNoAutorizadoException("Solo un médico autenticado puede realizar esta operación.");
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
        validarCambiosAntecedentes(request.enfermedades());
        validarCambiosAntecedentes(request.alergias());
    }

    /** Cada lista de cambios admite hasta {@value #MAXIMO_CAMBIOS_ANTECEDENTES} nombres. */
    private static final int MAXIMO_CAMBIOS_ANTECEDENTES = 100;

    private static void validarCambiosAntecedentes(CambiosAntecedentesRequest cambios) {
        if (cambios == null) {
            return;
        }
        for (List<String> nombres : Arrays.asList(cambios.agregar(), cambios.quitar())) {
            if (nombres == null) {
                continue;
            }
            if (nombres.size() > MAXIMO_CAMBIOS_ANTECEDENTES) {
                throw new DatosInvalidosException("Demasiados cambios en las enfermedades o alergias del paciente.");
            }
            for (String nombre : nombres) {
                if (estaVacio(nombre)) {
                    throw new DatosInvalidosException("El nombre de una enfermedad o alergia no puede estar vacío.");
                }
                if (nombre.trim().length() > AntecedentePaciente.LARGO_MAXIMO_NOMBRE) {
                    throw new DatosInvalidosException("El nombre de una enfermedad o alergia admite como máximo "
                            + AntecedentePaciente.LARGO_MAXIMO_NOMBRE + " caracteres.");
                }
            }
        }
    }

    /**
     * Agrega y quita enfermedades y alergias del paciente. Agregar una que ya tiene o
     * quitar una que no tiene no hace nada (sin distinguir mayúsculas).
     */
    private void aplicarCambiosAntecedentes(Paciente paciente, CambiosAntecedentesRequest enfermedades,
                                            CambiosAntecedentesRequest alergias) {
        if (sinCambios(enfermedades) && sinCambios(alergias)) {
            return;
        }
        List<AntecedentePaciente> actuales = antecedenteRepository.findByPacienteId(paciente.getId());
        aplicarCambios(paciente, TipoAntecedente.ENFERMEDAD, enfermedades, actuales);
        aplicarCambios(paciente, TipoAntecedente.ALERGIA, alergias, actuales);
    }

    private void aplicarCambios(Paciente paciente, TipoAntecedente tipo, CambiosAntecedentesRequest cambios,
                                List<AntecedentePaciente> actuales) {
        if (sinCambios(cambios)) {
            return;
        }
        Map<String, AntecedentePaciente> porClave = new LinkedHashMap<>();
        for (AntecedentePaciente antecedente : actuales) {
            if (antecedente.getTipo() == tipo) {
                porClave.put(clave(antecedente.getNombre()), antecedente);
            }
        }
        if (cambios.quitar() != null) {
            List<AntecedentePaciente> aQuitar = new ArrayList<>();
            for (String nombre : cambios.quitar()) {
                AntecedentePaciente existente = porClave.remove(clave(nombre));
                if (existente != null) {
                    aQuitar.add(existente);
                }
            }
            antecedenteRepository.deleteAll(aQuitar);
            // el índice único (lower(nombre)) exige borrar antes de volver a insertar
            antecedenteRepository.flush();
        }
        if (cambios.agregar() != null) {
            List<AntecedentePaciente> nuevos = new ArrayList<>();
            for (String nombre : cambios.agregar()) {
                String limpio = nombre.trim();
                if (porClave.containsKey(clave(limpio))) {
                    continue;
                }
                AntecedentePaciente nuevo = new AntecedentePaciente();
                nuevo.setPaciente(paciente);
                nuevo.setTipo(tipo);
                nuevo.setNombre(limpio);
                porClave.put(clave(limpio), nuevo);
                nuevos.add(nuevo);
            }
            antecedenteRepository.saveAll(nuevos);
        }
    }

    private static boolean sinCambios(CambiosAntecedentesRequest cambios) {
        return cambios == null
                || (cambios.agregar() == null || cambios.agregar().isEmpty())
                && (cambios.quitar() == null || cambios.quitar().isEmpty());
    }

    private static String clave(String nombre) {
        return nombre.trim().toLowerCase(Locale.ROOT);
    }

    /**
     * Enfermedades y alergias de un paciente que hizo alguna reserva (no cancelada) con
     * el médico autenticado (mismo acceso que su historia clínica, RF-14).
     *
     * @throws AccesoNoAutorizadoException la sesión no es de un médico activo
     * @throws DatosInvalidosException     falta el paciente
     * @throws AccessDeniedException       el paciente no es de este médico
     */
    @Transactional(readOnly = true)
    public AntecedentesPacienteDTO obtenerAntecedentes(SesionDTO sesion, Long pacienteId) {
        Medico medico = medicoDeLaSesion(sesion);
        if (pacienteId == null) {
            throw new DatosInvalidosException("El identificador del paciente es obligatorio.");
        }
        if (!puedeVerHistoria(medico, pacienteId)) {
            throw new AccessDeniedException("Solo puedes consultar la historia clínica de tus pacientes.");
        }
        List<AntecedentePaciente> antecedentes = antecedenteRepository.findByPacienteId(pacienteId);
        return new AntecedentesPacienteDTO(
                nombresDe(antecedentes, TipoAntecedente.ENFERMEDAD),
                nombresDe(antecedentes, TipoAntecedente.ALERGIA)
        );
    }

    private static List<String> nombresDe(List<AntecedentePaciente> antecedentes, TipoAntecedente tipo) {
        return antecedentes.stream()
                .filter(antecedente -> antecedente.getTipo() == tipo)
                .map(AntecedentePaciente::getNombre)
                .sorted(String.CASE_INSENSITIVE_ORDER)
                .toList();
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
        return buscarHistoria(paciente.getId(), criterios, pageable);
    }

    /**
     * RF-14 — Historia clínica completa (también consultas con otros médicos) de un paciente
     * que hizo alguna reserva (no cancelada) con el médico autenticado. El paciente sale de
     * {@code filtro.pacienteId()}.
     *
     * @throws AccesoNoAutorizadoException la sesión no es de un médico activo
     * @throws DatosInvalidosException     falta el paciente o {@code desde} es posterior a {@code hasta}
     * @throws AccessDeniedException       el paciente no es de este médico (tampoco se distingue
     *                                     si existe, para no revelar quién es paciente)
     */
    @Transactional(readOnly = true)
    public Page<ConsultaResumenDTO> listarHistoriaClinicaDePaciente(SesionDTO sesion, FiltroHistoriaClinica filtro,
                                                                    Pageable pageable)
            throws AccesoNoAutorizadoException {
        Medico medico = medicoDeLaSesion(sesion);
        if (filtro == null || filtro.pacienteId() == null) {
            throw new DatosInvalidosException("El identificador del paciente es obligatorio.");
        }
        if (!puedeVerHistoria(medico, filtro.pacienteId())) {
            throw new AccessDeniedException("Solo puedes consultar la historia clínica de tus pacientes.");
        }
        return buscarHistoria(filtro.pacienteId(), filtro, pageable);
    }

    /** El paciente hizo alguna reserva (no cancelada) en un turno del médico. */
    private boolean puedeVerHistoria(Medico medico, Long pacienteId) {
        return reservaRepository.pacienteReservoConMedico(medico.getId(), pacienteId);
    }

    private Page<ConsultaResumenDTO> buscarHistoria(Long pacienteId, FiltroHistoriaClinica criterios,
                                                    Pageable pageable) {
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
        Page<Consulta> pagina = consultaRepository.buscarHistoriaDelPaciente(
                pacienteId, criterios.especialidadId(), criterios.desde(), criterios.hasta(), ordenado
        );
        FotosDePerfil fotos = FotosDePerfil.firmar(
                storage, pagina.getContent().stream().map(c -> c.getReserva().getTurno().getMedico()).toList());
        return pagina.map(consulta -> convertirResumen(consulta, fotos));
    }

    private ConsultaResumenDTO convertirResumen(Consulta consulta, FotosDePerfil fotos) {
        ReservaOrden reserva = consulta.getReserva();
        Medico medico = reserva.getTurno().getMedico();
        return new ConsultaResumenDTO(
                consulta.getId(),
                reserva.getFecha(),
                medico.getNombre() + " " + medico.getApellido(),
                reserva.getTurno().getEspecialidad().getNombre(),
                consulta.getDiagnostico(),
                fotos.urlDe(medico)
        );
    }

    /**
     * RF-13 y RF-14 — Detalle completo de una consulta: el paciente ve las propias y el
     * médico, las de los pacientes que atendió o tiene agendados.
     *
     * @throws ConsultaInexistenteException la consulta no existe o no le corresponde a la
     *         sesión (no se distingue, para no revelar consultas ajenas)
     * @throws AccessDeniedException        el perfil de la sesión no es paciente ni médico
     */
    @Transactional(readOnly = true)
    public ConsultaDetalleDTO obtenerDetalleConsulta(SesionDTO sesion, Long consultaId)
            throws ConsultaInexistenteException, AccesoNoAutorizadoException {
        Medico medico = sesion != null && sesion.perfil() == Perfil.MEDICO ? medicoDeLaSesion(sesion) : null;
        Paciente paciente = medico != null
                ? null
                : PacienteDeSesion.resolver(sesion, usuarioRepository, "consultar su historia clínica");
        if (consultaId == null) {
            throw new DatosInvalidosException("El identificador de la consulta es obligatorio.");
        }
        Optional<Consulta> encontrada = medico != null
                ? consultaRepository.buscarDetalle(consultaId)
                        .filter(c -> puedeVerHistoria(medico, c.getReserva().getPaciente().getId()))
                : consultaRepository.buscarDetalleDelPaciente(consultaId, paciente.getId());
        Consulta consulta = encontrada
                .orElseThrow(() -> new ConsultaInexistenteException("La consulta no existe."));
        ReservaOrden reserva = consulta.getReserva();
        Medico atendio = reserva.getTurno().getMedico();
        Especialidad especialidad = reserva.getTurno().getEspecialidad();
        return new ConsultaDetalleDTO(
                consulta.getId(),
                reserva.getId(),
                reserva.getFecha(),
                new ReservaDetalleDTO.MedicoResumen(atendio.getId(), atendio.getNombre(), atendio.getApellido(),
                        FotosDePerfil.firmar(storage, List.of(atendio)).urlDe(atendio)),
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
