package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.AgendaTurnoDTO;
import com.grupo2_sem2_2026.medisync.dto.AltaTurnoRequest;
import com.grupo2_sem2_2026.medisync.dto.ConsultorioDTO;
import com.grupo2_sem2_2026.medisync.dto.ConsultorioFiltro;
import com.grupo2_sem2_2026.medisync.dto.DatosFormularioAltaDTO;
import com.grupo2_sem2_2026.medisync.dto.DiaAgendaDTO;
import com.grupo2_sem2_2026.medisync.dto.EspecialidadDTO;
import com.grupo2_sem2_2026.medisync.dto.EspecialidadFiltro;
import com.grupo2_sem2_2026.medisync.dto.FiltroTurnosMedico;
import com.grupo2_sem2_2026.medisync.dto.ModificacionTurnoRequest;
import com.grupo2_sem2_2026.medisync.dto.PreviewSuspensionDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservaDeTurnoDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.dto.SuspenderTurnoRequest;
import com.grupo2_sem2_2026.medisync.dto.TurnoDTO;
import com.grupo2_sem2_2026.medisync.dto.UsuarioDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.SolapamientoTurnoException;
import com.grupo2_sem2_2026.medisync.exception.TurnoInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.TurnoNoSuspendidoException;
import com.grupo2_sem2_2026.medisync.model.Consultorio;
import com.grupo2_sem2_2026.medisync.model.DiaSemana;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.EstadoCuenta;
import com.grupo2_sem2_2026.medisync.model.EstadoReserva;
import com.grupo2_sem2_2026.medisync.model.EstadoTurno;
import com.grupo2_sem2_2026.medisync.model.Funcionario;
import com.grupo2_sem2_2026.medisync.model.Genero;
import com.grupo2_sem2_2026.medisync.integration.SupabaseStorageIntegration;
import com.grupo2_sem2_2026.medisync.model.Medico;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.ReservaOrden;
import com.grupo2_sem2_2026.medisync.model.TipoSuspension;
import com.grupo2_sem2_2026.medisync.model.TurnoSemanal;
import com.grupo2_sem2_2026.medisync.model.Usuario;
import com.grupo2_sem2_2026.medisync.repository.ConsultorioRepository;
import com.grupo2_sem2_2026.medisync.repository.EspecialidadRepository;
import com.grupo2_sem2_2026.medisync.repository.ReservaRepository;
import com.grupo2_sem2_2026.medisync.repository.TurnoRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.DayOfWeek;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.ZoneId;
import java.time.temporal.ChronoUnit;
import java.time.temporal.TemporalAdjusters;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HexFormat;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.stream.Collectors;

/**
 * Turnos y agenda médica: alta, suspensión, habilitación y listados.
 */
@Service
public class TurnoService {

    private static final ZoneId ZONA_OPERACIONES = ZoneId.of("America/Montevideo");
    /** CU 2.2 (E2): topes de la agenda por lote y ventana por defecto (= horizonte del frontend). */
    static final int MAX_TURNOS_AGENDA = 50;
    static final int MAX_DIAS_AGENDA = 31;
    static final int DIAS_AGENDA_POR_DEFECTO = 28;

    private final CatalogoService catalogoService;
    private final UsuarioRepository usuarioRepository;
    private final ConsultorioRepository consultorioRepository;
    private final EspecialidadRepository especialidadRepository;
    private final TurnoRepository turnoRepository;
    private final ReservaRepository reservaRepository;
    private final SupabaseStorageIntegration storage;

    public TurnoService(
            CatalogoService catalogoService,
            UsuarioRepository usuarioRepository,
            ConsultorioRepository consultorioRepository,
            EspecialidadRepository especialidadRepository,
            TurnoRepository turnoRepository,
            ReservaRepository reservaRepository,
            SupabaseStorageIntegration storage
    ) {
        this.catalogoService = catalogoService;
        this.usuarioRepository = usuarioRepository;
        this.consultorioRepository = consultorioRepository;
        this.especialidadRepository = especialidadRepository;
        this.turnoRepository = turnoRepository;
        this.reservaRepository = reservaRepository;
        this.storage = storage;
    }

    /** RF-20 — reúne especialidades, consultorios y médicos para el formulario. */
    @Transactional(readOnly = true)
    public DatosFormularioAltaDTO obtenerDatosFormularioAlta(SesionDTO sesion) {
        validarPerfil(sesion, Perfil.FUNCIONARIO);
        List<EspecialidadDTO> especialidades = catalogoService
                .listarEspecialidades(new EspecialidadFiltro(null, null, null), Pageable.unpaged())
                .getContent();
        List<ConsultorioDTO> consultorios = catalogoService
                .listarConsultorios(new ConsultorioFiltro(null, null, null, null), Pageable.unpaged())
                .getContent();
        List<Medico> listados = usuarioRepository.buscarPorPerfil(Perfil.MEDICO)
                .stream()
                .filter(Medico.class::isInstance)
                .map(Medico.class::cast)
                .toList();
        List<String> rutasFoto = listados.stream()
                .map(Medico::getRutaFotoPerfil)
                .filter(Objects::nonNull)
                .distinct()
                .toList();
        Map<String, String> urlsFirmadas =
                storage.urlsFirmadasFotoPerfil(rutasFoto, FotoPerfilService.VIGENCIA_URL_SEGUNDOS);
        List<UsuarioDTO> medicos = listados.stream()
                .map(medico -> aUsuarioDTO(medico, medico.getRutaFotoPerfil() == null
                        ? null : urlsFirmadas.get(medico.getRutaFotoPerfil())))
                .toList();
        return new DatosFormularioAltaDTO(especialidades, consultorios, medicos);
    }

    /**
     * RF-20 — registra el turno solo después de validar datos, pertenencia
     * médico-especialidad y los dos ejes de RN-03.
     */
    @Transactional
    public TurnoDTO darAltaTurno(SesionDTO sesion, AltaTurnoRequest request)
            throws DatosInvalidosException, SolapamientoTurnoException {
        validarAlta(request);
        Funcionario funcionario = usuarioAutenticado(sesion, Perfil.FUNCIONARIO, Funcionario.class);
        Medico medico = buscarMedico(request.medicoId());
        Especialidad especialidad = especialidadRepository.findById(request.especialidadId())
                .orElseThrow(() -> new DatosInvalidosException("La especialidad seleccionada no existe."));
        Consultorio consultorio = consultorioRepository.findById(request.consultorioId())
                .orElseThrow(() -> new DatosInvalidosException("El consultorio seleccionado no existe."));

        boolean medicoTieneEspecialidad = medico.getEspecialidades().stream()
                .anyMatch(asignada -> request.especialidadId().equals(asignada.getId()));
        if (!medicoTieneEspecialidad) {
            throw new DatosInvalidosException("La especialidad no está asignada al médico seleccionado.");
        }

        List<TurnoSemanal> conflictosConsultorio = turnoRepository.buscarSolapadosPorConsultorio(
                request.consultorioId(), request.diaSemana(), request.horaInicio(), request.horaFin()
        );
        List<TurnoSemanal> conflictosMedico = turnoRepository.buscarSolapadosPorMedico(
                request.medicoId(), request.diaSemana(), request.horaInicio(), request.horaFin()
        );
        if (!conflictosConsultorio.isEmpty()) {
            throw new SolapamientoTurnoException("El consultorio ya está ocupado en ese día y horario.");
        }
        if (!conflictosMedico.isEmpty()) {
            throw new SolapamientoTurnoException("El médico ya tiene un turno asignado en ese día y horario.");
        }

        TurnoSemanal turno = new TurnoSemanal();
        turno.setDia(request.diaSemana());
        turno.setHoraInicio(request.horaInicio());
        turno.setHoraFin(request.horaFin());
        turno.setCantidadCupos(turno.getHoras().size()); // 1 número cada 30 minutos
        turno.setMedico(medico);
        turno.setEspecialidad(especialidad);
        turno.setConsultorio(consultorio);
        turno.setFuncionario(funcionario);
        turno.setEstadoTurno(EstadoTurno.HABILITADO);
        return aTurnoDTO(turnoRepository.save(turno));
    }

    /** RF-21 — previsualiza las reservas afectadas y la fecha resultante de RN-11. */
    @Transactional(readOnly = true)
    public PreviewSuspensionDTO previsualizarSuspension(SesionDTO sesion, Long turnoId, TipoSuspension tipo)
            throws TurnoInexistenteException {
        validarPerfil(sesion, Perfil.FUNCIONARIO);
        if (tipo == null) {
            throw new DatosInvalidosException("El tipo de suspensión es obligatorio.");
        }
        TurnoSemanal turno = buscarTurno(turnoId);
        List<ReservaOrden> reservas = reservasPendientes(turnoId);
        List<ReservaDeTurnoDTO> reservasDTO = aReservasDTO(reservas);
        return new PreviewSuspensionDTO(
                aTurnoDTO(turno), tipo, calcularFechaEntradaEnVigor(turno, reservas), reservasDTO,
                huellaReservas(reservas)
        );
    }

    /** RF-21 — vuelve a consultar reservas y confirma exclusivamente la fecha previsualizada. */
    @Transactional
    public TurnoDTO suspenderTurno(SesionDTO sesion, SuspenderTurnoRequest request)
            throws TurnoInexistenteException {
        validarPerfil(sesion, Perfil.FUNCIONARIO);
        if (request == null || request.turnoId() == null || request.tipo() == null
                || request.fechaEnVigorConfirmada() == null || request.huellaReservasConfirmadas() == null) {
            throw new DatosInvalidosException(
                    "Turno, tipo, fecha confirmada y huella de reservas de la previsualización son obligatorios."
            );
        }
        TurnoSemanal turno = reservaRepository.bloquearTurnoParaReserva(request.turnoId())
                .orElseThrow(() -> new TurnoInexistenteException("El turno solicitado no existe."));
        List<ReservaOrden> reservas = reservasPendientes(request.turnoId());
        if (!huellaReservas(reservas).equals(request.huellaReservasConfirmadas())) {
            throw new DatosInvalidosException(
                    "Las reservas cambiaron desde la previsualización. Vuelva a previsualizar la suspensión."
            );
        }
        LocalDate fechaCalculada = calcularFechaEntradaEnVigor(turno, reservas);
        if (!fechaCalculada.equals(request.fechaEnVigorConfirmada())) {
            throw new DatosInvalidosException(
                    "La fecha confirmada no coincide con la fecha de vigencia calculada para las reservas actuales."
            );
        }

        turno.setEstadoTurno(request.tipo() == TipoSuspension.TEMPORAL
                ? EstadoTurno.SUSPENDIDO_TEMPORAL
                : EstadoTurno.SUSPENDIDO_PERMANENTE);
        turno.setFechaSuspension(fechaCalculada);
        return aTurnoDTO(turnoRepository.save(turno));
    }

    /** RF-22 — habilita el turno y revalida ambos ejes de RN-03. */
    @Transactional
    public TurnoDTO habilitarTurno(SesionDTO sesion, Long turnoId, ModificacionTurnoRequest cambios)
            throws TurnoInexistenteException, SolapamientoTurnoException {
        validarPerfil(sesion, Perfil.FUNCIONARIO);
        TurnoSemanal turno = buscarTurno(turnoId);
        // RF-22: solo se habilita un turno previamente suspendido (temporal o permanente)
        if (turno.getEstadoTurno() == EstadoTurno.HABILITADO) {
            throw new TurnoNoSuspendidoException("El turno ya está habilitado: solo se pueden habilitar turnos suspendidos.");
        }
        // los cambios de día y franja son opcionales: lo no informado se conserva
        DiaSemana dia = cambios == null || cambios.diaSemana() == null ? turno.getDia() : cambios.diaSemana();
        LocalTime inicio = cambios == null || cambios.horaInicio() == null ? turno.getHoraInicio() : cambios.horaInicio();
        LocalTime fin = cambios == null || cambios.horaFin() == null ? turno.getHoraFin() : cambios.horaFin();
        if (inicio == null || fin == null || !inicio.isBefore(fin)) {
            throw new DatosInvalidosException("La hora de inicio debe ser anterior a la hora de fin.");
        }

        if (!inicio.equals(turno.getHoraInicio()) || !fin.equals(turno.getHoraFin())) {
            validarHorasAlineadas(inicio, fin);
        }

        boolean cambiaAgenda = dia != turno.getDia()
                || !inicio.equals(turno.getHoraInicio())
                || !fin.equals(turno.getHoraFin());
        if (cambiaAgenda) {
            if (!turnoRepository.buscarSolapadosPorConsultorioExcluyendoTurno(
                    turno.getConsultorio().getId(), dia, inicio, fin, turnoId
            ).isEmpty()) {
                throw new SolapamientoTurnoException("El consultorio ya está ocupado en ese día y horario.");
            }
            if (!turnoRepository.buscarSolapadosPorMedicoExcluyendoTurno(
                    turno.getMedico().getId(), dia, inicio, fin, turnoId
            ).isEmpty()) {
                throw new SolapamientoTurnoException("El médico ya tiene un turno en ese día y horario.");
            }
        }

        turno.setDia(dia);
        turno.setHoraInicio(inicio);
        turno.setHoraFin(fin);
        turno.setCantidadCupos(turno.getHoras().size());
        turno.setFechaSuspension(null);
        turno.setEstadoTurno(EstadoTurno.HABILITADO);
        return aTurnoDTO(turnoRepository.save(turno));
    }

    /** RF-24 — listado paginado por consultorio. */
    @Transactional(readOnly = true)
    public Page<TurnoDTO> listarTurnosPorConsultorio(SesionDTO sesion, Long consultorioId,
                                                     LocalDate fecha, Pageable pageable) {
        validarPerfil(sesion, null);
        if (consultorioId == null) {
            throw new DatosInvalidosException("El identificador del consultorio es obligatorio.");
        }
        return aPaginaDTO(turnoRepository.buscarPorConsultorio(consultorioId, pageable), fecha);
    }

    /**
     * Listado general del funcionario (pantallas «Suspender turno» y «Habilitar turno»): todos
     * los turnos, o solo los de un {@code estado}, en un único pedido en lugar de uno por
     * consultorio.
     */
    @Transactional(readOnly = true)
    public Page<TurnoDTO> listarTodosLosTurnos(SesionDTO sesion, EstadoTurno estado,
                                               LocalDate fecha, Pageable pageable) {
        validarPerfil(sesion, Perfil.FUNCIONARIO);
        Page<TurnoSemanal> pagina = estado == null
                ? turnoRepository.buscarTodos(pageable)
                : turnoRepository.buscarPorEstado(estado, pageable);
        return aPaginaDTO(pagina, fecha);
    }

    /**
     * CU 2.2 (E1) — turnos HABILITADO de todos los consultorios, para cualquier sesión: el
     * paciente elige dónde reservar con un solo listado en lugar de uno por consultorio.
     */
    @Transactional(readOnly = true)
    public Page<TurnoDTO> listarTurnosHabilitados(SesionDTO sesion, Pageable pageable) {
        validarPerfil(sesion, null);
        return aPaginaDTO(turnoRepository.buscarPorEstado(EstadoTurno.HABILITADO, pageable), null);
    }

    /**
     * CU 2.2 (E2) — agenda de un lote de turnos. Por cada turno HABILITADO pedido (los demás no
     * aparecen), las fechas de su día de semana dentro de [desde, hasta] con sus horas libres,
     * con las reservas de todo el lote en UNA consulta. Sin el corte de «ahora» (RN-06 vive en la
     * reserva): las horas ya pasadas de hoy viajan y el cliente las oculta.
     *
     * @throws DatosInvalidosException sin turnos, más de {@value #MAX_TURNOS_AGENDA} turnos,
     *                                 {@code hasta} anterior a {@code desde} o ventana de más de
     *                                 {@value #MAX_DIAS_AGENDA} días
     */
    @Transactional(readOnly = true)
    public List<AgendaTurnoDTO> agendaDeLote(SesionDTO sesion, List<Long> turnoIds,
                                             LocalDate desde, LocalDate hasta) {
        validarPerfil(sesion, null);
        List<Long> ids = turnoIds == null ? List.of()
                : turnoIds.stream().filter(Objects::nonNull).distinct().toList();
        if (ids.isEmpty()) {
            throw new DatosInvalidosException("Indique al menos un turno.");
        }
        if (ids.size() > MAX_TURNOS_AGENDA) {
            throw new DatosInvalidosException(
                    "Se pueden consultar hasta " + MAX_TURNOS_AGENDA + " turnos por vez.");
        }
        LocalDate inicio = desde == null ? LocalDate.now(ZONA_OPERACIONES) : desde;
        LocalDate fin = hasta == null ? inicio.plusDays(DIAS_AGENDA_POR_DEFECTO - 1) : hasta;
        if (fin.isBefore(inicio)) {
            throw new DatosInvalidosException("La fecha 'hasta' no puede ser anterior a 'desde'.");
        }
        if (ChronoUnit.DAYS.between(inicio, fin) + 1 > MAX_DIAS_AGENDA) {
            throw new DatosInvalidosException(
                    "La agenda abarca como máximo " + MAX_DIAS_AGENDA + " días.");
        }

        Map<Long, TurnoSemanal> habilitados = turnoRepository.findAllById(ids).stream()
                .filter(turno -> turno.getEstadoTurno() == EstadoTurno.HABILITADO)
                .collect(Collectors.toMap(TurnoSemanal::getId, turno -> turno));
        if (habilitados.isEmpty()) {
            return List.of();
        }
        // agrupadas por (turno, fecha): getHorasDisponibles solo mira la hora de cada reserva
        Map<Long, Map<LocalDate, List<ReservaOrden>>> reservas = reservaRepository
                .buscarActivasPorTurnosEntreFechas(List.copyOf(habilitados.keySet()), inicio, fin)
                .stream()
                .collect(Collectors.groupingBy(
                        reserva -> reserva.getTurno().getId(),
                        Collectors.groupingBy(ReservaOrden::getFecha)));

        return ids.stream()
                .filter(habilitados::containsKey)
                .map(id -> {
                    TurnoSemanal turno = habilitados.get(id);
                    Map<LocalDate, List<ReservaOrden>> delTurno = reservas.getOrDefault(id, Map.of());
                    List<DiaAgendaDTO> dias = fechasDelDia(turno.getDia(), inicio, fin).stream()
                            .map(fecha -> new DiaAgendaDTO(fecha,
                                    turno.getHorasDisponibles(delTurno.getOrDefault(fecha, List.of()))))
                            .toList();
                    return new AgendaTurnoDTO(id, dias);
                })
                .toList();
    }

    /** Fechas que caen en [dia] dentro de [desde, hasta], ambos inclusive. */
    private List<LocalDate> fechasDelDia(DiaSemana dia, LocalDate desde, LocalDate hasta) {
        List<LocalDate> fechas = new ArrayList<>();
        LocalDate fecha = desde.with(TemporalAdjusters.nextOrSame(diaSemanaJava(dia)));
        while (!fecha.isAfter(hasta)) {
            fechas.add(fecha);
            fecha = fecha.plusWeeks(1);
        }
        return fechas;
    }

    /**
     * Página de turnos con nombre y foto del médico. Las reservas de toda la página salen en UNA
     * consulta (rango de 7 días o la {@code fecha} pedida) y las fotos en UNA llamada a Storage.
     */
    private Page<TurnoDTO> aPaginaDTO(Page<TurnoSemanal> pagina, LocalDate fecha) {
        List<TurnoSemanal> turnos = pagina.getContent();
        FotosDePerfil fotos = FotosDePerfil.firmar(
                storage, turnos.stream().map(TurnoSemanal::getMedico).toList());
        Map<Long, Map<LocalDate, List<ReservaOrden>>> reservas = reservasActivasPorTurnoYFecha(turnos, fecha);
        return pagina.map(turno -> {
            LocalDate fechaTurno = fecha == null ? fechaDeReferencia(turno) : fecha;
            List<ReservaOrden> delDia = reservas
                    .getOrDefault(turno.getId(), Map.of())
                    .getOrDefault(fechaTurno, List.of());
            return aTurnoDTO(turno, delDia, null,
                    nombreCompleto(turno.getMedico()), fotos.urlDe(turno.getMedico()));
        });
    }

    private Map<Long, Map<LocalDate, List<ReservaOrden>>> reservasActivasPorTurnoYFecha(
            List<TurnoSemanal> turnos, LocalDate fecha) {
        if (turnos.isEmpty()) {
            return Map.of();
        }
        // sin fecha, cada turno mira su próxima ocurrencia: siempre cae en los próximos 7 días
        LocalDate desde = fecha == null ? LocalDate.now(ZONA_OPERACIONES) : fecha;
        LocalDate hasta = fecha == null ? desde.plusDays(6) : fecha;
        return reservaRepository.buscarActivasPorTurnosEntreFechas(
                        turnos.stream().map(TurnoSemanal::getId).toList(), desde, hasta)
                .stream()
                .collect(Collectors.groupingBy(
                        reserva -> reserva.getTurno().getId(),
                        Collectors.groupingBy(ReservaOrden::getFecha)));
    }

    /**
     * RF-18 — turnos del médico autenticado con su cantidad de reservas no canceladas. Con
     * {@code fecha}, el filtro y la cantidad miran ese día; sin ella, todas las fechas.
     */
    @Transactional(readOnly = true)
    public Page<TurnoDTO> listarTurnosDelMedico(SesionDTO sesion, FiltroTurnosMedico filtro,
                                                LocalDate fecha, Pageable pageable) {
        validarPerfil(sesion, Perfil.MEDICO);
        validarRangoReservas(filtro);
        Long medicoId = idUsuario(sesion);
        Page<TurnoSemanal> pagina = turnoRepository.buscarPorMedico(
                medicoId,
                filtro == null ? null : filtro.minimoReservas(),
                filtro == null ? null : filtro.maximoReservas(),
                fecha,
                EstadoReserva.CANCELADO,
                pageable
        );
        // Una consulta de reservas (y, sin fecha, una de conteos) para toda la página, en lugar
        // de dos consultas por turno.
        List<TurnoSemanal> turnos = pagina.getContent();
        Map<Long, Map<LocalDate, List<ReservaOrden>>> reservas = reservasActivasPorTurnoYFecha(turnos, fecha);
        Map<Long, Long> totales = fecha != null || turnos.isEmpty()
                ? Map.of()
                : reservaRepository.contarReservasActivasPorTurno(
                                turnos.stream().map(TurnoSemanal::getId).toList())
                        .stream()
                        .collect(Collectors.toMap(fila -> (Long) fila[0], fila -> (Long) fila[1]));
        return pagina.map(turno -> {
            LocalDate fechaTurno = fecha == null ? fechaDeReferencia(turno) : fecha;
            List<ReservaOrden> delDia = reservas
                    .getOrDefault(turno.getId(), Map.of())
                    .getOrDefault(fechaTurno, List.of());
            // con fecha, la cantidad es la de ese día; sin fecha, la de todas las fechas
            long cantidad = fecha != null ? delDia.size() : totales.getOrDefault(turno.getId(), 0L);
            return aTurnoDTO(turno, delDia, cantidad, null, null);
        });
    }

    /** RF-14 — reservas no canceladas de la fecha, por hora y número; solo para el médico asignado. */
    @Transactional(readOnly = true)
    public List<ReservaDeTurnoDTO> listarPacientesDelTurno(SesionDTO sesion, Long turnoId, LocalDate fecha)
            throws TurnoInexistenteException, AccesoNoAutorizadoException {
        if (sesion == null || sesion.perfil() == null
                || (sesion.perfil() != Perfil.MEDICO && sesion.perfil() != Perfil.FUNCIONARIO)) {
            throw new AccesoNoAutorizadoException("Solo médicos y funcionarios pueden consultar pacientes del turno.");
        }
        if (fecha == null) {
            throw new DatosInvalidosException("La fecha es obligatoria.");
        }
        TurnoSemanal turno = buscarTurno(turnoId);
        if (sesion.perfil() == Perfil.MEDICO && !turno.getMedico().getId().equals(idUsuario(sesion))) {
            throw new AccesoNoAutorizadoException("Solo el médico asignado al turno puede consultar sus pacientes.");
        }
        return aReservasDTO(reservaRepository.buscarActivasPorTurnoYFecha(turnoId, fecha));
    }

    private void validarAlta(AltaTurnoRequest request) {
        if (request == null || request.diaSemana() == null || request.horaInicio() == null
                || request.horaFin() == null || request.medicoId() == null
                || request.especialidadId() == null || request.consultorioId() == null) {
            throw new DatosInvalidosException("Todos los datos del turno son obligatorios.");
        }
        if (!request.horaInicio().isBefore(request.horaFin())) {
            throw new DatosInvalidosException("La hora de inicio debe ser anterior a la hora de fin.");
        }
        validarHorasAlineadas(request.horaInicio(), request.horaFin());
    }

    private void validarHorasAlineadas(LocalTime inicio, LocalTime fin) {
        if (!enPuntoOYMedia(inicio) || !enPuntoOYMedia(fin)) {
            throw new DatosInvalidosException(
                    "Las horas del turno deben caer en punto o y media (00 o 30 minutos)."
            );
        }
    }

    private boolean enPuntoOYMedia(LocalTime hora) {
        return hora.getMinute() % 30 == 0 && hora.getSecond() == 0 && hora.getNano() == 0;
    }

    private void validarRangoReservas(FiltroTurnosMedico filtro) {
        if (filtro != null && (filtro.minimoReservas() != null && filtro.minimoReservas() < 0
                || filtro.maximoReservas() != null && filtro.maximoReservas() < 0
                || filtro.minimoReservas() != null && filtro.maximoReservas() != null
                && filtro.minimoReservas() > filtro.maximoReservas())) {
            throw new DatosInvalidosException("El rango de cantidad de reservas no es válido.");
        }
    }

    private void validarPerfil(SesionDTO sesion, Perfil perfilEsperado) {
        if (sesion == null || sesion.usuarioId() == null
                || (perfilEsperado != null && sesion.perfil() != perfilEsperado)) {
            throw new AccesoNoAutorizadoException("La sesión no tiene un perfil autorizado para esta operación.");
        }
    }

    private <T extends Usuario> T usuarioAutenticado(SesionDTO sesion, Perfil perfil, Class<T> tipo) {
        validarPerfil(sesion, perfil);
        Usuario usuario = usuarioRepository.findById(idUsuario(sesion))
                .orElseThrow(() -> new AccesoNoAutorizadoException("La sesión no corresponde a un usuario activo."));
        if (!tipo.isInstance(usuario) || !usuario.isActivo()) {
            throw new AccesoNoAutorizadoException("La sesión no corresponde a un usuario activo del perfil requerido.");
        }
        return tipo.cast(usuario);
    }

    private Long idUsuario(SesionDTO sesion) {
        try {
            return Long.valueOf(sesion.usuarioId());
        } catch (NumberFormatException exception) {
            throw new AccesoNoAutorizadoException("La sesión no identifica un usuario válido.");
        }
    }

    private Medico buscarMedico(Long medicoId) {
        Usuario usuario = usuarioRepository.findById(medicoId)
                .orElseThrow(() -> new DatosInvalidosException("El médico seleccionado no existe."));
        if (!(usuario instanceof Medico medico) || !medico.isActivo()) {
            throw new DatosInvalidosException("El usuario seleccionado no es un médico activo.");
        }
        return medico;
    }

    private TurnoSemanal buscarTurno(Long turnoId) {
        if (turnoId == null) {
            throw new TurnoInexistenteException("El turno solicitado no existe.");
        }
        return turnoRepository.findById(turnoId)
                .orElseThrow(() -> new TurnoInexistenteException("El turno solicitado no existe."));
    }

    private LocalDate calcularFechaEntradaEnVigor(TurnoSemanal turno, List<ReservaOrden> reservas) {
        LocalDate hoy = LocalDate.now(ZONA_OPERACIONES);
        LocalDate ultimaReservaPendiente = reservas.stream()
                .map(ReservaOrden::getFecha)
                .filter(fecha -> !fecha.isBefore(hoy))
                .max(LocalDate::compareTo)
                .orElse(null);
        if (ultimaReservaPendiente == null) {
            return hoy;
        }

        DayOfWeek diaTurno = diaSemanaJava(turno.getDia());
        long diasHastaSiguienteTurno = Math.floorMod(
                diaTurno.getValue() - ultimaReservaPendiente.getDayOfWeek().getValue(), 7
        );
        if (diasHastaSiguienteTurno == 0) {
            diasHastaSiguienteTurno = 7;
        }
        LocalDate fechaCandidata = ultimaReservaPendiente.plus(diasHastaSiguienteTurno, ChronoUnit.DAYS);
        return fechaCandidata;
    }

    private List<ReservaOrden> reservasPendientes(Long turnoId) {
        LocalDate hoy = LocalDate.now(ZONA_OPERACIONES);
        return reservaRepository.buscarReservasConfirmadasPorTurno(turnoId).stream()
                .filter(reserva -> reserva.getEstado() == EstadoReserva.RESERVADO
                        || reserva.getEstado() == EstadoReserva.EMITIDO)
                .filter(reserva -> !reserva.getFecha().isBefore(hoy))
                .toList();
    }

    private String huellaReservas(List<ReservaOrden> reservas) {
        String contenido = reservas.stream()
                .sorted(Comparator.comparing(ReservaOrden::getId))
                .map(reserva -> reserva.getId() + "|" + reserva.getFecha() + "|"
                        + reserva.getNumero() + "|" + reserva.getEstado().name())
                .reduce("", (acumulado, reserva) -> acumulado + reserva + "\n");
        try {
            byte[] hash = MessageDigest.getInstance("SHA-256")
                    .digest(contenido.getBytes(StandardCharsets.UTF_8));
            return HexFormat.of().formatHex(hash);
        } catch (NoSuchAlgorithmException exception) {
            throw new IllegalStateException("No está disponible SHA-256 para validar la previsualización.", exception);
        }
    }

    private DayOfWeek diaSemanaJava(DiaSemana dia) {
        return switch (dia) {
            case LUNES -> DayOfWeek.MONDAY;
            case MARTES -> DayOfWeek.TUESDAY;
            case MIERCOLES -> DayOfWeek.WEDNESDAY;
            case JUEVES -> DayOfWeek.THURSDAY;
            case VIERNES -> DayOfWeek.FRIDAY;
            case SABADO -> DayOfWeek.SATURDAY;
            case DOMINGO -> DayOfWeek.SUNDAY;
        };
    }

    /** Próxima ocurrencia del día del turno (hoy inclusive), America/Montevideo. */
    private LocalDate fechaDeReferencia(TurnoSemanal turno) {
        LocalDate hoy = LocalDate.now(ZONA_OPERACIONES);
        long dias = Math.floorMod(
                diaSemanaJava(turno.getDia()).getValue() - hoy.getDayOfWeek().getValue(), 7
        );
        return hoy.plusDays(dias);
    }

    private TurnoDTO aTurnoDTO(TurnoSemanal turno) {
        return aTurnoDTO(turno, fechaDeReferencia(turno));
    }

    private TurnoDTO aTurnoDTO(TurnoSemanal turno, LocalDate fecha) {
        return aTurnoDTO(turno, fecha, null);
    }

    private TurnoDTO aTurnoDTO(TurnoSemanal turno, LocalDate fecha, Long cantidadReservas) {
        return aTurnoDTO(turno, fecha, cantidadReservas, null, null);
    }

    private TurnoDTO aTurnoDTO(TurnoSemanal turno, LocalDate fecha, Long cantidadReservas,
                               String nombreMedico, String urlFotoMedico) {
        return aTurnoDTO(turno, reservaRepository.buscarActivasPorTurnoYFecha(turno.getId(), fecha),
                cantidadReservas, nombreMedico, urlFotoMedico);
    }

    /** Variante con las reservas activas del día ya resueltas (listados por lote). */
    private TurnoDTO aTurnoDTO(TurnoSemanal turno, List<ReservaOrden> reservas, Long cantidadReservas,
                               String nombreMedico, String urlFotoMedico) {
        return new TurnoDTO(
                turno.getId(), turno.getDia(), turno.getHoraInicio(), turno.getHoraFin(),
                turno.getMedico().getId(), turno.getEspecialidad().getId(),
                turno.getConsultorio().getId(), turno.getCantidadCupos(), turno.getEstadoTurno(),
                turno.getHorasDisponibles(reservas), cantidadReservas, nombreMedico, urlFotoMedico
        );
    }

    private static String nombreCompleto(Usuario usuario) {
        return usuario.getNombre() + " " + usuario.getApellido();
    }

    /** Reservas con la foto de cada paciente (firmadas en un solo lote). */
    private List<ReservaDeTurnoDTO> aReservasDTO(List<ReservaOrden> reservas) {
        FotosDePerfil fotos = FotosDePerfil.firmar(
                storage, reservas.stream().map(ReservaOrden::getPaciente).toList());
        return reservas.stream().map(reserva -> aReservaDTO(reserva, fotos)).toList();
    }

    private ReservaDeTurnoDTO aReservaDTO(ReservaOrden reserva, FotosDePerfil fotos) {
        Usuario paciente = reserva.getPaciente();
        return new ReservaDeTurnoDTO(
                reserva.getId(), reserva.getNumero(), nombreCompleto(paciente),
                paciente.getDni(), reserva.getEstado(), paciente.getId(), reserva.getHora(),
                fotos.urlDe(paciente)
        );
    }

    private UsuarioDTO aUsuarioDTO(Medico medico, String urlFotoPerfil) {
        Long especialidadId = medico.getEspecialidades().size() == 1
                ? medico.getEspecialidades().iterator().next().getId()
                : null;
        Genero genero = medico.getGenero() == null ? null : Genero.valueOf(medico.getGenero());
        EstadoCuenta estado = medico.isActivo() ? EstadoCuenta.ACTIVA : EstadoCuenta.DADA_DE_BAJA;
        return new UsuarioDTO(
                medico.getId(), medico.getDni(), medico.getNombre(), medico.getApellido(),
                medico.getCorreo(), genero, medico.getTipo(), estado, especialidadId, urlFotoPerfil
        );
    }
}
