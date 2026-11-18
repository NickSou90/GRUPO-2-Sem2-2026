package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.AltaConsultorioRequest;
import com.grupo2_sem2_2026.medisync.dto.AltaEspecialidadRequest;
import com.grupo2_sem2_2026.medisync.dto.AltaPacienteRequest;
import com.grupo2_sem2_2026.medisync.dto.ConsultorioDTO;
import com.grupo2_sem2_2026.medisync.dto.ConsultorioFiltro;
import com.grupo2_sem2_2026.medisync.dto.EspecialidadDTO;
import com.grupo2_sem2_2026.medisync.dto.EspecialidadFiltro;
import com.grupo2_sem2_2026.medisync.dto.PacienteDTO;
import com.grupo2_sem2_2026.medisync.dto.ReporteImportacionDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.ArchivoInvalidoException;
import com.grupo2_sem2_2026.medisync.exception.ConsultorioDuplicadoException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.EspecialidadDuplicadaException;
import com.grupo2_sem2_2026.medisync.exception.EspecialidadInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.PacienteDuplicadoException;
import com.grupo2_sem2_2026.medisync.exception.UsuarioDuplicadoException;
import com.grupo2_sem2_2026.medisync.model.Consultorio;
import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.repository.BusquedaTexto;
import com.grupo2_sem2_2026.medisync.repository.ConsultorioRepository;
import com.grupo2_sem2_2026.medisync.repository.EspecialidadRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import jakarta.persistence.criteria.Predicate;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import java.util.ArrayList;
import java.util.List;
import java.util.Optional;

/**
 * Datos base del sistema (RF-25 a RF-31): especialidades médicas, pacientes del
 * padrón y consultorios. Las altas masivas delegan en CsvImportService (CU 3.6).
 * Cubre además la parte de especialidades de RF-18.
 */
@Service
public class CatalogoService {

    private final EspecialidadRepository especialidadRepository;
    private final ConsultorioRepository consultorioRepository;
    private final UsuarioRepository usuarioRepository;
    private final CsvImportService csvImportService;
    private final ProcesadorEspecialidadesCsv procesadorEspecialidadesCsv;
    private final ProcesadorPacientesCsv procesadorPacientesCsv;
    private final ProcesadorConsultoriosCsv procesadorConsultoriosCsv;

    public CatalogoService(
            EspecialidadRepository especialidadRepository,
            ConsultorioRepository consultorioRepository,
            UsuarioRepository usuarioRepository,
            CsvImportService csvImportService,
            ProcesadorEspecialidadesCsv procesadorEspecialidadesCsv,
            ProcesadorPacientesCsv procesadorPacientesCsv,
            ProcesadorConsultoriosCsv procesadorConsultoriosCsv
    ) {
        this.especialidadRepository = especialidadRepository;
        this.consultorioRepository = consultorioRepository;
        this.usuarioRepository = usuarioRepository;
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
    @Transactional
    public EspecialidadDTO darAltaEspecialidad(AltaEspecialidadRequest request)
            throws DatosInvalidosException, EspecialidadDuplicadaException {
        if (request == null) {
            throw new DatosInvalidosException("El request de alta de especialidad no puede ser nulo");
        }
        if (request.nombre() == null || request.nombre().trim().isEmpty()) {
            throw new DatosInvalidosException("El nombre de la especialidad es obligatorio");
        }
        String nombreNormalizado = request.nombre().trim();
        if (nombreNormalizado.length() > 100) {
            throw new DatosInvalidosException("El nombre de la especialidad no puede superar los 100 caracteres");
        }

        if (especialidadRepository.existsByNombre(nombreNormalizado)) {
            throw new EspecialidadDuplicadaException("Ya existe una especialidad con el nombre: " + nombreNormalizado);
        }

        Especialidad especialidad = new Especialidad();
        especialidad.setNombre(nombreNormalizado);
        especialidad.setDescripcion(request.descripcion() != null ? request.descripcion().trim() : null);
        especialidad.setRequierePase(request.requierePase());

        Especialidad guardada = especialidadRepository.save(especialidad);

        return new EspecialidadDTO(
                guardada.getId(),
                guardada.getNombre(),
                guardada.getDescripcion(),
                guardada.isRequierePase()
        );
    }

    /**
     * RF-25 — CU 3.6 alta masiva por CSV: reporte con filas dadas de alta y
     * motivos de rechazo.
     *
     * @throws ArchivoInvalidoException Flujo Alt. A — no es CSV, vacío o encabezado incorrecto
     */
    public ReporteImportacionDTO importarEspecialidadesCsv(MultipartFile archivoCsv)
            throws ArchivoInvalidoException {
        return csvImportService.importar(
                archivoCsv, EsquemasImportacionCsv.ESPECIALIDADES, procesadorEspecialidadesCsv
        );
    }

    /**
     * RF-29 — CU 3.5 Configurar pase previo de una especialidad (crítico):
     * aplica solo a reservas nuevas; no afecta las ya realizadas.
     */
    @Transactional
    public EspecialidadDTO configurarPasePrevio(SesionDTO sesion, Long especialidadId, Boolean requierePase)
            throws EspecialidadInexistenteException {
        validarAdministrador(sesion);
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
    @Transactional(readOnly = true)
    public Page<EspecialidadDTO> listarEspecialidades(EspecialidadFiltro filtro, Pageable pageable) {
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
        Specification<Especialidad> spec = (root, query, cb) -> {
            List<Predicate> predicates = new ArrayList<>();

            // Coincidencia parcial sin distinguir mayúsculas ni tildes
            if (nombre != null) {
                predicates.add(BusquedaTexto.contiene(cb, root.get("nombre"), nombre));
            }
            if (criterios.requierePase() != null) {
                predicates.add(cb.equal(root.get("requierePase"), criterios.requierePase()));
            }

            return cb.and(predicates.toArray(new Predicate[0]));
        };

        return especialidadRepository.findAll(spec, paginado)
                .map(especialidad -> new EspecialidadDTO(
                        especialidad.getId(),
                        especialidad.getNombre(),
                        especialidad.getDescripcion(),
                        especialidad.isRequierePase()
                ));
    }

    private void validarAdministrador(SesionDTO sesion) {
        if (sesion == null || sesion.perfil() != Perfil.ADMINISTRADOR) {
            throw new AccesoNoAutorizadoException(
                    "Solo un administrador puede configurar el pase previo de una especialidad."
            );
        }
    }

    /**
     * RF-26 — CU 3.2 Alta de Paciente, individual (crítico): registra en el
     * padrón con {@code registrado=false}; no crea cuenta de acceso (el
     * paciente se registra luego, CU 2.1). La historia clínica no se persiste
     * aparte (es el conjunto de sus consultas): queda vacía sin crear filas.
     *
     * <p>El formato se valida con las mismas reglas que la carga masiva
     * (ValidacionDatosPaciente).</p>
     *
     * @throws DatosInvalidosException    Flujo Alt. A — campos faltantes o con formato inválido
     * @throws PacienteDuplicadoException Flujo Alt. B — ya existe un paciente con esa cédula
     * @throws UsuarioDuplicadoException  el correo ya pertenece a otro usuario (índice usuario_email_uk)
     */
    @Transactional
    public PacienteDTO darAltaPaciente(AltaPacienteRequest request)
            throws DatosInvalidosException, PacienteDuplicadoException, UsuarioDuplicadoException {
        if (request == null) {
            throw new DatosInvalidosException("El request de alta de paciente no puede ser nulo");
        }
        String cedula = recortar(request.cedula());
        String nombre = recortar(request.nombre());
        String apellido = recortar(request.apellido());
        String email = recortar(request.email());

        Optional<String> motivoInvalido = ValidacionDatosPaciente.motivoInvalido(cedula, nombre, apellido, email);
        if (motivoInvalido.isPresent()) {
            throw new DatosInvalidosException(motivoInvalido.get());
        }

        if (usuarioRepository.existsByCiAndTipo(cedula, Perfil.PACIENTE)) {
            throw new PacienteDuplicadoException("Ya existe un paciente con la cédula: " + cedula);
        }
        if (usuarioRepository.existsByEmail(email)) {
            throw new UsuarioDuplicadoException("El correo ya está asociado a otro usuario");
        }

        Paciente paciente = new Paciente();
        paciente.setDni(cedula);
        paciente.setNombre(nombre);
        paciente.setApellido(apellido);
        paciente.setCorreo(email);
        paciente.setActivo(true);
        paciente.setRegistrado(false);

        Paciente guardado;
        try {
            guardado = usuarioRepository.saveAndFlush(paciente);
        } catch (DataIntegrityViolationException e) {
            // Dos altas simultaneas pasaron los chequeos: decide el indice unico de la base
            throw new PacienteDuplicadoException("Ya existe un paciente con esa cédula o un usuario con ese correo");
        }

        return new PacienteDTO(
                guardado.getId(),
                guardado.getDni(),
                guardado.getNombre(),
                guardado.getApellido(),
                guardado.getCorreo()
        );
    }

    private static String recortar(String valor) {
        if (valor == null || valor.trim().isEmpty()) {
            return null;
        }
        return valor.trim();
    }

    /**
     * RF-26 — CU 3.6 alta masiva por CSV.
     *
     * @throws ArchivoInvalidoException Flujo Alt. A — no es CSV, vacío o encabezado incorrecto
     */
    public ReporteImportacionDTO importarPacientesCsv(MultipartFile archivoCsv)
            throws ArchivoInvalidoException {
        return csvImportService.importar(archivoCsv, EsquemasImportacionCsv.PACIENTES, procesadorPacientesCsv);
    }

    /**
     * RF-28 — CU 3.4 Alta de Consultorio, individual (crítico).
     *
     * @throws ConsultorioDuplicadoException Flujo Alt. B — mismo número y piso
     */
    @Transactional
    public ConsultorioDTO darAltaConsultorio(AltaConsultorioRequest request)
            throws DatosInvalidosException, ConsultorioDuplicadoException {
        if (request == null) {
            throw new DatosInvalidosException("El request de alta de consultorio no puede ser nulo");
        }
        if (request.numero() <= 0) {
            throw new DatosInvalidosException("El número de consultorio debe ser un entero positivo");
        }
        if (request.piso() < 0) {
            throw new DatosInvalidosException("El piso del consultorio no puede ser negativo");
        }
        if (request.ubicacion() != null && request.ubicacion().trim().length() > 100) {
            throw new DatosInvalidosException("La ubicación no puede superar los 100 caracteres");
        }

        if (consultorioRepository.existsByNumeroAndPiso(request.numero(), request.piso())) {
            throw new ConsultorioDuplicadoException(
                    "Ya existe un consultorio con el número " + request.numero() + " en el piso " + request.piso()
            );
        }

        Consultorio consultorio = new Consultorio();
        consultorio.setNumero(request.numero());
        consultorio.setPiso(request.piso());
        consultorio.setUbicacion(request.ubicacion() != null ? request.ubicacion().trim() : null);

        Consultorio guardado = consultorioRepository.save(consultorio);

        return new ConsultorioDTO(
                guardado.getId(),
                guardado.getNumero(),
                guardado.getPiso(),
                guardado.getUbicacion()
        );
    }

    /**
     * RF-28 — CU 3.6 alta masiva por CSV.
     *
     * @throws ArchivoInvalidoException Flujo Alt. A — no es CSV, vacío o encabezado incorrecto
     */
    public ReporteImportacionDTO importarConsultoriosCsv(MultipartFile archivoCsv)
            throws ArchivoInvalidoException {
        return csvImportService.importar(
                archivoCsv, EsquemasImportacionCsv.CONSULTORIOS, procesadorConsultoriosCsv
        );
    }

    /** RF-31 — Listado de consultorios con filtros por piso, ID y número. */
    @Transactional(readOnly = true)
    public Page<ConsultorioDTO> listarConsultorios(ConsultorioFiltro filtro, Pageable pageable) {
        // Orden solo por número de consultorio (ASC por defecto); se ignora el sort libre del cliente
        Pageable base = pageable != null ? pageable : PageRequest.of(0, 20);
        Sort.Direction direccion = filtro != null && filtro.orden() == DireccionOrden.DESC
                ? Sort.Direction.DESC : Sort.Direction.ASC;
        Pageable resolucionPageable = base.isUnpaged()
                ? Pageable.unpaged(Sort.by(direccion, "numero"))
                : PageRequest.of(base.getPageNumber(), base.getPageSize(), Sort.by(direccion, "numero"));

        Specification<Consultorio> spec = (root, query, cb) -> {
            List<Predicate> predicates = new ArrayList<>();

            if (filtro != null) {
                if (filtro.consultorioId() != null) {
                    predicates.add(cb.equal(root.get("id"), filtro.consultorioId()));
                }
                if (filtro.piso() != null) {
                    predicates.add(cb.equal(root.get("piso"), filtro.piso()));
                }
                if (filtro.numero() != null) {
                    predicates.add(cb.equal(root.get("numero"), filtro.numero()));
                }
            }

            return cb.and(predicates.toArray(new Predicate[0]));
        };

        Page<Consultorio> pagina = consultorioRepository.findAll(spec, resolucionPageable);

        return pagina.map(c -> new ConsultorioDTO(
                c.getId(),
                c.getNumero(),
                c.getPiso(),
                c.getUbicacion()
        ));
    }
}
