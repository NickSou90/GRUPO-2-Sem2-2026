package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.AltaConsultorioRequest;
import com.grupo2_sem2_2026.medisync.dto.AltaEspecialidadRequest;
import com.grupo2_sem2_2026.medisync.dto.AltaPacienteRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.dto.ConsultorioDTO;
import com.grupo2_sem2_2026.medisync.dto.ConsultorioFiltro;
import com.grupo2_sem2_2026.medisync.dto.EspecialidadDTO;
import com.grupo2_sem2_2026.medisync.dto.EspecialidadFiltro;
import com.grupo2_sem2_2026.medisync.dto.EsquemaCsv;
import com.grupo2_sem2_2026.medisync.dto.PacienteDTO;
import com.grupo2_sem2_2026.medisync.dto.ReporteImportacionDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.ArchivoInvalidoException;
import com.grupo2_sem2_2026.medisync.exception.ConsultorioDuplicadoException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.EspecialidadDuplicadaException;
import com.grupo2_sem2_2026.medisync.exception.EspecialidadInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.PacienteDuplicadoException;
import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.repository.EspecialidadRepository;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

/**
 * Datos base del sistema (RF-25 a RF-31): especialidades médicas, pacientes del
 * padrón y consultorios. Las altas masivas delegan en CsvImportService (CU 3.6).
 * Cubre además la parte de especialidades de RF-18.
 */
@Service
public class CatalogoService {

    private static final EsquemaCsv ESQUEMA_ESPECIALIDADES =
            new EsquemaCsv("especialidad", java.util.List.of("nombre", "descripcion", "requierePase"));
    private static final EsquemaCsv ESQUEMA_PACIENTES =
            new EsquemaCsv("paciente", java.util.List.of("cedula", "nombre", "apellido", "email"));
    private static final EsquemaCsv ESQUEMA_CONSULTORIOS =
            new EsquemaCsv("consultorio", java.util.List.of("numero", "piso"));

    private final AuthService authService;
    private final EspecialidadRepository especialidadRepository;
    private final CsvImportService csvImportService;
    private final ProcesadorEspecialidadesCsv procesadorEspecialidadesCsv;
    private final ProcesadorPacientesCsv procesadorPacientesCsv;
    private final ProcesadorConsultoriosCsv procesadorConsultoriosCsv;

    public CatalogoService(
            AuthService authService,
            EspecialidadRepository especialidadRepository,
            CsvImportService csvImportService,
            ProcesadorEspecialidadesCsv procesadorEspecialidadesCsv,
            ProcesadorPacientesCsv procesadorPacientesCsv,
            ProcesadorConsultoriosCsv procesadorConsultoriosCsv
    ) {
        this.authService = authService;
        this.especialidadRepository = especialidadRepository;
        this.csvImportService = csvImportService;
        this.procesadorEspecialidadesCsv = procesadorEspecialidadesCsv;
        this.procesadorPacientesCsv = procesadorPacientesCsv;
        this.procesadorConsultoriosCsv = procesadorConsultoriosCsv;
    }

    /**
     * RF-25 — CU 3.1 Alta de Especialidad, individual (crítico).
     *
     * @throws EspecialidadDuplicadaException Flujo Alt. B — ya existe con ese nombre
     */
    public EspecialidadDTO darAltaEspecialidad(AltaEspecialidadRequest request)
            throws DatosInvalidosException, EspecialidadDuplicadaException {
        throw new UnsupportedOperationException("Sprint 1 — CU 3.1 Alta de Especialidades (RF-25)");
    }

    /**
     * RF-25 — CU 3.6 alta masiva por CSV: reporte con filas dadas de alta y
     * motivos de rechazo.
     *
     * @throws ArchivoInvalidoException Flujo Alt. A — no es CSV, vacío o encabezado incorrecto
     */
    public ReporteImportacionDTO importarEspecialidadesCsv(MultipartFile archivoCsv)
            throws ArchivoInvalidoException {
        return csvImportService.importar(archivoCsv, ESQUEMA_ESPECIALIDADES, procesadorEspecialidadesCsv);
    }

    /**
     * RF-29 — CU 3.5 Configurar pase previo de una especialidad (crítico):
     * aplica solo a reservas nuevas; no afecta las ya realizadas.
     */
    @Transactional
    public EspecialidadDTO configurarPasePrevio(String token, Long especialidadId, Boolean requierePase)
            throws EspecialidadInexistenteException {
        validarAdministrador(token);
        if (especialidadId == null || requierePase == null) {
            throw new DatosInvalidosException("La especialidad y el nuevo valor de pase previo son obligatorios.");
        }

        Especialidad especialidad = especialidadRepository.bloquearPorId(especialidadId)
                .orElseThrow(() -> new EspecialidadInexistenteException(
                        "La especialidad solicitada no existe."
                ));
        especialidad.setRequierePase(requierePase);
        Especialidad actualizada = especialidadRepository.save(especialidad);
        return new EspecialidadDTO(
                actualizada.getId(),
                actualizada.getNombre(),
                actualizada.getDescripcion(),
                actualizada.isRequierePase()
        );
    }

    /** RF-30 + RF-18 (parte 2) — Listado de especialidades con filtro por nombre
     *  e indicación de pase, con ordenamiento y paginación. */
    public Page<EspecialidadDTO> listarEspecialidades(EspecialidadFiltro filtro, Pageable pageable) {
        return buscarEspecialidades(filtro, pageable);
    }

    /** Listado de especialidades para el CU 3.5, disponible al administrador autenticado. */
    public Page<EspecialidadDTO> listarEspecialidades(String token, EspecialidadFiltro filtro, Pageable pageable) {
        validarAdministrador(token);
        return buscarEspecialidades(filtro, pageable);
    }

    private Page<EspecialidadDTO> buscarEspecialidades(EspecialidadFiltro filtro, Pageable pageable) {
        EspecialidadFiltro criterios = filtro == null ? new EspecialidadFiltro(null, null, null) : filtro;
        String nombre = criterios.nombre() == null || criterios.nombre().isBlank()
                ? null
                : criterios.nombre().trim();
        Sort.Direction direccion = criterios.orden() == null || criterios.orden() == DireccionOrden.ASC
                ? Sort.Direction.ASC
                : Sort.Direction.DESC;
        Sort ordenNombre = Sort.by(direccion, "nombre");
        Pageable paginado = pageable == null || pageable.isUnpaged()
                ? Pageable.unpaged(ordenNombre)
                : PageRequest.of(pageable.getPageNumber(), pageable.getPageSize(), ordenNombre);
        return especialidadRepository.buscar(nombre, criterios.requierePase(), paginado)
                .map(especialidad -> new EspecialidadDTO(
                        especialidad.getId(),
                        especialidad.getNombre(),
                        especialidad.getDescripcion(),
                        especialidad.isRequierePase()
                ));
    }

    private void validarAdministrador(String token) {
        SesionDTO sesion = authService.validarSesion(token);
        if (sesion == null || sesion.perfil() != Perfil.ADMINISTRADOR) {
            throw new AccesoNoAutorizadoException(
                    "Solo un administrador puede consultar o configurar especialidades."
            );
        }
    }

    /**
     * RF-26 — CU 3.2 Alta de Paciente, individual (crítico, sprint 2): registra
     * en el padrón y crea su historia clínica vacía; no crea cuenta de acceso
     * (el paciente se registra luego, RF-07).
     */
    public PacienteDTO darAltaPaciente(AltaPacienteRequest request)
            throws DatosInvalidosException, PacienteDuplicadoException {
        throw new UnsupportedOperationException("Sprint 2 — CU 3.2 Alta de Paciente (RF-26)");
    }

    /**
     * RF-26 — CU 3.6 alta masiva por CSV.
     *
     * @throws ArchivoInvalidoException Flujo Alt. A — no es CSV, vacío o encabezado incorrecto
     */
    public ReporteImportacionDTO importarPacientesCsv(MultipartFile archivoCsv)
            throws ArchivoInvalidoException {
        return csvImportService.importar(archivoCsv, ESQUEMA_PACIENTES, procesadorPacientesCsv);
    }

    /**
     * RF-28 — CU 3.4 Alta de Consultorio, individual (crítico).
     *
     * @throws ConsultorioDuplicadoException Flujo Alt. B — mismo número
     */
    public ConsultorioDTO darAltaConsultorio(AltaConsultorioRequest request)
            throws DatosInvalidosException, ConsultorioDuplicadoException {
        throw new UnsupportedOperationException("Sprint 1 — CU 3.4 Alta de Consultorios (RF-28)");
    }

    /**
     * RF-28 — CU 3.6 alta masiva por CSV.
     *
     * @throws ArchivoInvalidoException Flujo Alt. A — no es CSV, vacío o encabezado incorrecto
     */
    public ReporteImportacionDTO importarConsultoriosCsv(MultipartFile archivoCsv)
            throws ArchivoInvalidoException {
        return csvImportService.importar(archivoCsv, ESQUEMA_CONSULTORIOS, procesadorConsultoriosCsv);
    }

    /** RF-31 — Listado de consultorios con filtros por piso, ID y número. */
    public Page<ConsultorioDTO> listarConsultorios(ConsultorioFiltro filtro, Pageable pageable) {
        throw new UnsupportedOperationException("Sprint 1 — RF-31");
    }
}
