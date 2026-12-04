package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.config.ActorSistema;
import com.grupo2_sem2_2026.medisync.dto.AltaUsuarioRequest;
import com.grupo2_sem2_2026.medisync.dto.EditarPerfilRequest;
import com.grupo2_sem2_2026.medisync.dto.PerfilDTO;
import com.grupo2_sem2_2026.medisync.dto.RegistroPacienteRequest;
import com.grupo2_sem2_2026.medisync.dto.RegistroPacienteResponse;
import com.grupo2_sem2_2026.medisync.dto.ReporteImportacionDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.dto.UsuarioDTO;
import com.grupo2_sem2_2026.medisync.dto.UsuarioFiltro;
import com.grupo2_sem2_2026.medisync.exception.AccesoNoAutorizadoException;
import com.grupo2_sem2_2026.medisync.exception.CorreoFueraDeDominioException;
import com.grupo2_sem2_2026.medisync.exception.CuentaYaRegistradaException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.EspecialidadInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.FallaServicioAuthException;
import com.grupo2_sem2_2026.medisync.exception.PacienteInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.UsuarioDuplicadoException;
import com.grupo2_sem2_2026.medisync.exception.UsuarioInexistenteException;
import com.grupo2_sem2_2026.medisync.integration.SupabaseAuthIntegration;
import com.grupo2_sem2_2026.medisync.integration.SupabaseStorageIntegration;
import com.grupo2_sem2_2026.medisync.model.Administrador;
import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import com.grupo2_sem2_2026.medisync.model.Especialidad;
import com.grupo2_sem2_2026.medisync.model.EstadoCuenta;
import com.grupo2_sem2_2026.medisync.model.Funcionario;
import com.grupo2_sem2_2026.medisync.model.Genero;
import com.grupo2_sem2_2026.medisync.model.Medico;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.TipoBaja;
import com.grupo2_sem2_2026.medisync.model.Usuario;
import com.grupo2_sem2_2026.medisync.repository.BusquedaTexto;
import com.grupo2_sem2_2026.medisync.repository.EspecialidadRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import jakarta.persistence.criteria.Predicate;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.web.multipart.MultipartFile;

import java.time.Clock;
import java.time.OffsetDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Objects;
import java.util.UUID;
import java.util.regex.Pattern;

/**
 * Cuentas y perfiles de usuario (RF-05, RF-07, RF-27, RF-33, RF-34): edición de
 * perfil, registro de pacientes, alta/baja de usuarios internos y búsquedas.
 * No gestiona credenciales ni sesiones (delegado en AuthService).
 */
@Service
public class UsuarioService {

    private static final Logger log = LoggerFactory.getLogger(UsuarioService.class);

    private static final Pattern CI_PATTERN = Pattern.compile("\\d{7,8}");
    /** RN-07 — dominio de los correos institucionales si no se define DOMINIO_INSTITUCIONAL. */
    private static final String DOMINIO_INSTITUCIONAL_POR_DEFECTO = "matute.uk";
    private static final int LARGO_MAXIMO_TELEFONO = 30;
    private static final int LARGO_MAXIMO_DOMICILIO = 255;

    private final UsuarioRepository usuarioRepository;
    private final EspecialidadRepository especialidadRepository;
    private final SupabaseAuthIntegration supabaseAuthIntegration;
    private final SupabaseStorageIntegration storage;
    private final NotificacionService notificacionService;
    private final CsvImportService csvImportService;
    private final ProcesadorUsuariosCsv procesadorUsuariosCsv;
    private final EnlacesFront enlacesFront;
    /** Sufijo que exige RN-07, con la arroba (por ejemplo {@code @matute.uk}). */
    private final String dominioInstitucional;
    /** Hora de la aceptación de la política de privacidad en el registro (V20). */
    private Clock reloj = Clock.systemUTC();

    public UsuarioService(
            UsuarioRepository usuarioRepository,
            EspecialidadRepository especialidadRepository,
            SupabaseAuthIntegration supabaseAuthIntegration,
            SupabaseStorageIntegration storage,
            NotificacionService notificacionService,
            CsvImportService csvImportService,
            ProcesadorUsuariosCsv procesadorUsuariosCsv,
            EnlacesFront enlacesFront,
            @Value("${DOMINIO_INSTITUCIONAL:" + DOMINIO_INSTITUCIONAL_POR_DEFECTO + "}") String dominioInstitucional
    ) {
        this.usuarioRepository = usuarioRepository;
        this.especialidadRepository = especialidadRepository;
        this.supabaseAuthIntegration = supabaseAuthIntegration;
        this.storage = storage;
        this.notificacionService = notificacionService;
        this.csvImportService = csvImportService;
        this.procesadorUsuariosCsv = procesadorUsuariosCsv;
        this.enlacesFront = enlacesFront;
        String dominio = dominioInstitucional == null || dominioInstitucional.isBlank()
                ? DOMINIO_INSTITUCIONAL_POR_DEFECTO
                : dominioInstitucional.trim().toLowerCase();
        this.dominioInstitucional = dominio.startsWith("@") ? dominio : "@" + dominio;
    }

    /** Solo para pruebas. */
    void setReloj(Clock reloj) {
        this.reloj = reloj;
    }

    /** Soporte RF-05 — datos del perfil del usuario autenticado (precarga del formulario). */
    @Transactional(readOnly = true)
    public PerfilDTO obtenerPerfil(SesionDTO sesion) {
        return aPerfilDTO(usuarioDeLaSesion(sesion));
    }

    /**
     * RF-05 — Editar datos personales del perfil propio; nunca modifica credenciales.
     *
     * @param usuarioId id del perfil a editar ({@code PUT /api/usuarios/{id}}); debe ser el de la sesión
     * @throws AccesoNoAutorizadoException el perfil no es el del usuario autenticado
     */
    @Transactional
    public PerfilDTO editarPerfil(SesionDTO sesion, Long usuarioId, EditarPerfilRequest request) {
        if (request == null) {
            throw new DatosInvalidosException("Los datos de perfil no pueden ser nulos.");
        }
        Usuario usuario = usuarioDeLaSesion(sesion);
        if (!usuario.getId().equals(usuarioId)) {
            throw new AccesoNoAutorizadoException("Solo puedes editar tu propio perfil.");
        }

        String telefono = request.telefono() == null ? null : request.telefono().trim();
        String domicilio = request.domicilio() == null ? null : request.domicilio().trim();
        // largos de las columnas usuario.telefono y usuario.domicilio (V1): sin el control, la base
        // rechaza el valor y el cliente recibe un error interno en vez del motivo
        if (telefono != null && telefono.length() > LARGO_MAXIMO_TELEFONO) {
            throw new DatosInvalidosException(
                    "El teléfono no puede superar los " + LARGO_MAXIMO_TELEFONO + " caracteres.");
        }
        if (domicilio != null && domicilio.length() > LARGO_MAXIMO_DOMICILIO) {
            throw new DatosInvalidosException(
                    "El domicilio no puede superar los " + LARGO_MAXIMO_DOMICILIO + " caracteres.");
        }

        if (request.notificacionesEmail() != null && !(usuario instanceof Paciente)) {
            throw new DatosInvalidosException("La preferencia de notificaciones solo corresponde a pacientes.");
        }

        if (telefono != null) {
            usuario.setTelefono(telefono);
        }
        if (domicilio != null) {
            usuario.setDomicilio(domicilio);
        }
        if (request.genero() != null) {
            usuario.setGenero(request.genero().name());
        }
        if (usuario instanceof Paciente paciente && request.notificacionesEmail() != null) {
            paciente.setNotificacionesEmail(request.notificacionesEmail());
        }
        return aPerfilDTO(usuarioRepository.save(usuario));
    }

    private Usuario usuarioDeLaSesion(SesionDTO sesion) {
        Long id;
        try {
            id = Long.valueOf(sesion.usuarioId());
        } catch (NumberFormatException | NullPointerException sinId) {
            throw new AccesoNoAutorizadoException("La sesión no identifica un usuario válido.");
        }
        return usuarioRepository.findById(id)
                .orElseThrow(() -> new UsuarioInexistenteException("El usuario de la sesión no existe."));
    }

    private PerfilDTO aPerfilDTO(Usuario usuario) {
        Genero genero = null;
        if (usuario.getGenero() != null) {
            try {
                genero = Genero.valueOf(usuario.getGenero().toUpperCase());
            } catch (IllegalArgumentException generoDesconocido) {
                genero = null;
            }
        }
        return new PerfilDTO(
                usuario.getNombre(),
                usuario.getApellido(),
                usuario.getCorreo(),
                usuario.getTelefono(),
                usuario.getDomicilio(),
                genero,
                usuario instanceof Paciente paciente ? paciente.isNotificacionesEmail() : null,
                usuario.getDni()
        );
    }

    /**
     * RF-07 — CU 2.1 Registro de Paciente (crítico)
     *
     * <p>Transaccional con la fila del padrón bloqueada: serializa registros
     * concurrentes de la misma cédula. La cuenta de Supabase se crea dentro de la
     * transacción (con timeout, spring.http.clients.*) y el guardado local se hace
     * con flush para detectar el fallo antes de devolver. Si la transacción se
     * revierte, se compensa eliminando la cuenta de Auth recién creada.</p>
     */
    @ActorSistema("REGISTRO_PACIENTE")
    @Transactional
    public RegistroPacienteResponse registrarPaciente(RegistroPacienteRequest request) {
        if (request == null) {
            throw new DatosInvalidosException("Los datos de registro son obligatorios.");
        }

        String ci = request.cedula() == null ? null : request.cedula().trim();
        // Supabase Auth guarda el correo en minúsculas; se normaliza igual para no divergir
        String email = request.email() == null ? null : request.email().trim().toLowerCase(Locale.ROOT);
        String password = request.password();
        validarDatosRegistro(ci, email, password);
        // Ley 18.331 art. 9 y 18: consentimiento expreso para tratar datos de salud (V20)
        if (!Boolean.TRUE.equals(request.aceptaPrivacidad())) {
            throw new DatosInvalidosException("Para registrarte debes aceptar la política de privacidad.");
        }

        Paciente paciente = usuarioRepository.bloquearPacientePorCiParaRegistro(ci)
                .orElseThrow(() -> new PacienteInexistenteException(
                        "La cédula no corresponde a un paciente del padrón."
                ));
        if (paciente.isRegistrado() || paciente.getAuthId() != null) {
            throw new CuentaYaRegistradaException("El paciente ya tiene una cuenta registrada.");
        }
        // Evita crear una cuenta externa cuando el correo ya está ocupado.
        // El índice único resuelve las colisiones concurrentes durante el flush.
        if (usuarioRepository.existsByEmailEnOtroUsuario(email, paciente.getId())) {
            throw new CuentaYaRegistradaException("El correo ya está asociado a una cuenta.");
        }

        UUID authId = supabaseAuthIntegration.registrarCuenta(email, password);
        if (authId == null) {
            throw new FallaServicioAuthException("Supabase Auth no confirmó la creación de la cuenta.");
        }
        boolean compensacionTransaccional = compensarRegistroSiSeRevierte(authId);
        try {
            paciente.setAuthId(authId);
            paciente.setCorreo(email);
            paciente.setActivo(true);
            paciente.setRegistrado(true);
            paciente.aceptarPoliticaPrivacidad(PoliticaPrivacidad.VERSION_VIGENTE, OffsetDateTime.now(reloj));
            Paciente pacienteRegistrado = (Paciente) usuarioRepository.saveAndFlush(paciente);
            if (pacienteRegistrado == null || pacienteRegistrado.getId() == null) {
                throw new IllegalStateException("No se pudo persistir el registro del paciente.");
            }
            return new RegistroPacienteResponse(
                    pacienteRegistrado.getId(),
                    pacienteRegistrado.getNombre(),
                    pacienteRegistrado.getApellido(),
                    pacienteRegistrado.getCorreo()
            );
        } catch (RuntimeException exception) {
            if (!compensacionTransaccional) compensarRegistroAuth(authId);
            if (exception instanceof DataIntegrityViolationException && esDuplicadoDeRegistro(exception)) {
                throw new CuentaYaRegistradaException("La cédula o el correo ya tienen una cuenta registrada.");
            }
            throw exception;
        }
    }

    private boolean compensarRegistroSiSeRevierte(UUID authId) {
        if (!TransactionSynchronizationManager.isSynchronizationActive()
                || !TransactionSynchronizationManager.isActualTransactionActive()) return false;
        TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
            @Override
            public void afterCompletion(int status) {
                if (status == STATUS_ROLLED_BACK) {
                    compensarRegistroAuth(authId);
                } else if (status == STATUS_UNKNOWN) {
                    log.error("Resultado de transacción desconocido para el registro Auth {}: requiere reconciliación.", authId);
                }
            }
        });
        return true;
    }

    private void compensarRegistroAuth(UUID authId) {
        try {
            supabaseAuthIntegration.eliminarCuenta(authId);
        } catch (RuntimeException exception) {
            log.error("No se pudo compensar el registro Auth {}: requiere reconciliación.", authId, exception);
        }
    }

    private boolean esDuplicadoDeRegistro(Throwable exception) {
        for (Throwable causa = exception; causa != null; causa = causa.getCause()) {
            if (causa instanceof org.hibernate.exception.ConstraintViolationException violacion) {
                String nombre = violacion.getConstraintName();
                if ("usuario_email_uk".equals(nombre) || "usuario_ci_tipo_uk".equals(nombre)) return true;
            }
        }
        return false;
    }

    private void validarDatosRegistro(String ci, String email, String password) {
        if (ci == null || !CI_PATTERN.matcher(ci).matches()) {
            throw new DatosInvalidosException("La cédula debe contener 7 u 8 dígitos.");
        }
        if (email == null || email.length() > 254 || !ValidacionCorreo.esValido(email)) {
            throw new DatosInvalidosException("El correo electrónico no es válido.");
        }
        if (password == null || password.isBlank()) {
            throw new DatosInvalidosException("La contraseña es obligatoria.");
        }
        if (password.length() < 8) {
            throw new DatosInvalidosException("La contraseña debe contener al menos 8 caracteres.");
        }
    }

    /**
     * RF-27 — CU 3.3 Alta de Usuarios, individual (crítico)
     */
    @Transactional
    public UsuarioDTO darAltaUsuario(AltaUsuarioRequest request) {
        if (request == null) {
            throw new DatosInvalidosException("Los datos de alta son obligatorios.");
        }
        if (request.perfil() == null) {
            throw new DatosInvalidosException("El perfil es obligatorio.");
        }
        if (request.perfil() == Perfil.PACIENTE) {
            throw new DatosInvalidosException("El alta de pacientes se realiza por el padrón de pacientes.");
        }

        String ci = request.cedula() == null ? null : request.cedula().trim();
        String email = request.email() == null ? null : request.email().trim().toLowerCase();
        String nombre = request.nombre() == null ? null : request.nombre().trim();
        String apellido = request.apellido() == null ? null : request.apellido().trim();

        if (ci == null || !CI_PATTERN.matcher(ci).matches()) {
            throw new DatosInvalidosException("La cédula debe contener 7 u 8 dígitos numéricos.");
        }
        if (nombre == null || nombre.isBlank()) {
            throw new DatosInvalidosException("El nombre es obligatorio.");
        }
        if (apellido == null || apellido.isBlank()) {
            throw new DatosInvalidosException("El apellido es obligatorio.");
        }
        if (email == null || email.isBlank() || !ValidacionCorreo.esValido(email)) {
            throw new DatosInvalidosException("El correo electrónico tiene un formato inválido.");
        }

        // RN-07: Dominio institucional
        if (!email.endsWith(dominioInstitucional)) {
            throw new CorreoFueraDeDominioException("El correo debe pertenecer al dominio institucional " + dominioInstitucional);
        }

        // Verificación de especialidad para Médicos
        Especialidad esp = null;
        if (request.perfil() == Perfil.MEDICO) {
            if (request.especialidadId() == null) {
                throw new DatosInvalidosException("La especialidad es obligatoria para el perfil médico.");
            }
            esp = especialidadRepository.findById(request.especialidadId())
                    .orElseThrow(() -> new EspecialidadInexistenteException("La especialidad indicada no existe."));
        }

        // Unicidad
        // la misma cédula puede repetirse entre tipos distintos; no dentro del mismo tipo
        if (usuarioRepository.existsByCiAndTipo(ci, request.perfil())) {
            throw new UsuarioDuplicadoException("Ya existe un usuario con la cédula indicada para ese perfil.");
        }
        if (usuarioRepository.existsByEmail(email)) {
            throw new UsuarioDuplicadoException("Ya existe un usuario con el correo indicado.");
        }

        // Pasos 9 y 10: cuenta en Supabase Auth sin contraseña, con su código de activación
        SupabaseAuthIntegration.CuentaPendiente cuenta = supabaseAuthIntegration.crearCuentaSinPassword(email);

        // Paso 2: Persistir entidad en estado inactivo (pendiente de activación)
        Usuario usuario;
        switch (request.perfil()) {
            case MEDICO -> {
                Medico medico = new Medico();
                if (esp != null) {
                    medico.getEspecialidades().add(esp);
                }
                usuario = medico;
            }
            case ADMINISTRADOR -> usuario = new Administrador();
            default -> usuario = new Funcionario();
        }

        usuario.setDni(ci);
        usuario.setNombre(nombre);
        usuario.setApellido(apellido);
        usuario.setCorreo(email);
        usuario.setActivo(false); // Pendiente de activación
        usuario.setTipo(request.perfil());
        usuario.setAuthId(cuenta.authId());

        // con flush para detectar el fallo acá: si no se guarda, la cuenta de Auth quedaría huérfana
        Usuario guardado;
        try {
            guardado = usuarioRepository.saveAndFlush(usuario);
        } catch (RuntimeException fallaAlGuardar) {
            supabaseAuthIntegration.eliminarCuenta(cuenta.authId());
            throw fallaAlGuardar;
        }

        // Paso 11: correo con el enlace de activación
        notificacionService.enviarCorreoActivacion(email, enlacesFront.activacion(cuenta.tokenActivacion()));

        Long espId = (guardado instanceof Medico m && !m.getEspecialidades().isEmpty())
                ? m.getEspecialidades().iterator().next().getId()
                : request.especialidadId();

        return new UsuarioDTO(
                guardado.getId(),
                guardado.getDni(),
                guardado.getNombre(),
                guardado.getApellido(),
                guardado.getCorreo(),
                null,
                guardado.getTipo(),
                EstadoCuenta.PENDIENTE_ACTIVACION,
                espId,
                null
        );
    }

    /**
     * RF-27 (D-024) — Reenvía el enlace de activación de una cuenta interna pendiente. El enlace
     * dura 1 hora; sin esto, una cuenta que no se activó a tiempo quedaba trabada (volver a darla
     * de alta da 409). El código nuevo invalida el anterior. No modifica la base.
     *
     * <p>Va sin transacción a propósito: dentro de una, {@code enviarCorreoActivacion} guarda
     * además el aviso de bienvenida (ya guardado en el alta) y deja el envío para el commit;
     * con una de solo lectura ese INSERT falla y el correo no sale.</p>
     *
     * @throws UsuarioInexistenteException el usuario no existe
     * @throws DatosInvalidosException     es un paciente (no se activa por enlace: completa su
     *                                     registro, CU 2.1) o la cuenta no tiene usuario en Auth
     * @throws CuentaYaRegistradaException la cuenta ya está activa, o ya se activó en Auth y
     *                                     después se dio de baja
     */
    public void reenviarActivacion(Long usuarioId) {
        if (usuarioId == null) {
            throw new DatosInvalidosException("El ID de usuario es obligatorio.");
        }
        Usuario usuario = usuarioRepository.findById(usuarioId)
                .orElseThrow(() -> new UsuarioInexistenteException("El usuario no existe."));
        if (usuario.getTipo() == Perfil.PACIENTE || usuario instanceof Paciente) {
            throw new DatosInvalidosException(
                    "Los pacientes no se activan por enlace: completan su registro desde el sitio.");
        }
        if (usuario.isActivo()) {
            throw new CuentaYaRegistradaException("La cuenta ya está activa.");
        }
        if (usuario.getAuthId() == null) {
            throw new DatosInvalidosException(
                    "La cuenta no tiene usuario en el servicio de autenticación: debe darse de baja y volver a darse de alta.");
        }

        String token = supabaseAuthIntegration.regenerarTokenActivacion(usuario.getCorreo());
        notificacionService.enviarCorreoActivacion(usuario.getCorreo(), enlacesFront.activacion(token));
    }

    /**
     * RF-27 — CU 3.6 alta masiva de usuarios por CSV
     */
    public ReporteImportacionDTO importarUsuariosCsv(MultipartFile archivoCsv) {
        return csvImportService.importar(archivoCsv, EsquemasImportacionCsv.USUARIOS, procesadorUsuariosCsv);
    }

    /** RF-33 — Listar y buscar usuarios */
    @Transactional(readOnly = true)
    public Page<UsuarioDTO> listarUsuarios(UsuarioFiltro filtro, Pageable pageable) {
        // El orden solo puede ser por apellido (ASC por defecto): ignorar el sort libre del cliente
        // evita un 500 por propiedades inexistentes. El id desempata para paginar de forma estable.
        Pageable base = pageable != null ? pageable : PageRequest.of(0, 20);
        Sort.Direction direccion = filtro != null && filtro.orden() == DireccionOrden.DESC
                ? Sort.Direction.DESC : Sort.Direction.ASC;
        Pageable resolucionPageable = base.isUnpaged()
                ? Pageable.unpaged(Sort.by(direccion, "apellido").and(Sort.by("id")))
                : PageRequest.of(base.getPageNumber(), base.getPageSize(),
                        Sort.by(direccion, "apellido").and(Sort.by("id")));

        Specification<Usuario> spec = (root, query, cb) -> {
            List<Predicate> predicates = new ArrayList<>();

            if (filtro != null) {
                // Coincidencia parcial sin distinguir mayúsculas ni tildes
                if (filtro.nombre() != null && !filtro.nombre().isBlank()) {
                    String nombre = filtro.nombre().trim();
                    predicates.add(cb.or(
                            BusquedaTexto.contiene(cb, root.get("nombre"), nombre),
                            BusquedaTexto.contiene(cb, root.get("apellido"), nombre)
                    ));
                }
                if (filtro.cedula() != null && !filtro.cedula().isBlank()) {
                    predicates.add(cb.equal(root.get("dni"), filtro.cedula().trim()));
                }
                // Igual que el filtro por nombre
                if (filtro.correo() != null && !filtro.correo().isBlank()) {
                    predicates.add(BusquedaTexto.contiene(cb, root.get("correo"), filtro.correo().trim()));
                }
                if (filtro.genero() != null) {
                    predicates.add(cb.equal(root.get("genero"), filtro.genero().name()));
                }
                if (filtro.perfil() != null) {
                    predicates.add(cb.equal(root.get("tipo"), filtro.perfil()));
                }
            }

            return cb.and(predicates.toArray(new Predicate[0]));
        };

        Page<Usuario> pagina = usuarioRepository.findAll(spec, resolucionPageable);

        List<String> rutasFoto = pagina.getContent().stream()
                .map(Usuario::getRutaFotoPerfil)
                .filter(Objects::nonNull)
                .distinct()
                .toList();
        Map<String, String> urlsFirmadas =
                storage.urlsFirmadasFotoPerfil(rutasFoto, FotoPerfilService.VIGENCIA_URL_SEGUNDOS);

        return pagina.map(u -> {
            Long espId = (u instanceof Medico m && !m.getEspecialidades().isEmpty())
                    ? m.getEspecialidades().iterator().next().getId()
                    : null;

            Genero gen = null;
            if (u.getGenero() != null) {
                try {
                    gen = Genero.valueOf(u.getGenero().toUpperCase());
                } catch (IllegalArgumentException ignored) {}
            }

            EstadoCuenta estado = u.isActivo() ? EstadoCuenta.ACTIVA : EstadoCuenta.PENDIENTE_ACTIVACION;

            return new UsuarioDTO(
                    u.getId(),
                    u.getDni(),
                    u.getNombre(),
                    u.getApellido(),
                    u.getCorreo(),
                    gen,
                    u.getTipo(),
                    estado,
                    espId,
                    u.getRutaFotoPerfil() == null ? null : urlsFirmadas.get(u.getRutaFotoPerfil())
            );
        });
    }

    /**
     * RF-34 — Dar de baja un usuario (RN-09)
     */
    @Transactional
    public TipoBaja darBajaUsuario(SesionDTO sesion, Long usuarioId) {
        // RF-34: un administrador no puede darse de baja a sí mismo (perdería el acceso)
        if (sesion != null && sesion.usuarioId() != null && sesion.usuarioId().equals(String.valueOf(usuarioId))) {
            throw new DatosInvalidosException("No puedes darte de baja a ti mismo.");
        }
        return darBajaUsuario(usuarioId);
    }

    /**
     * RF-34 — baja según RN-09. Si el usuario tiene historial que conservar (paciente con
     * reservas; médico con turnos reservados; funcionario que creó turnos o emitió órdenes) la
     * baja es lógica: {@code activo = false}, que impide iniciar sesión y usar el token, y no se
     * borra nada. Si no, la baja es física: se elimina el registro, lo que cuelga solo de él
     * (notificaciones en cualquier perfil; médico: turnos sin reservas; funcionario: anuncios)
     * y su cuenta de Supabase Auth.
     */
    @Transactional
    public TipoBaja darBajaUsuario(Long usuarioId) {
        if (usuarioId == null) {
            throw new DatosInvalidosException("El ID de usuario es obligatorio.");
        }

        Usuario usuario = usuarioRepository.findById(usuarioId)
                .orElseThrow(() -> new UsuarioInexistenteException("El usuario a dar de baja no existe."));
        Perfil perfil = usuario.getTipo() == null ? Perfil.ADMINISTRADOR : usuario.getTipo();

        if (tieneHistorial(perfil, usuarioId)) {
            usuario.setActivo(false);
            usuarioRepository.save(usuario);
            return TipoBaja.LOGICA;
        }

        // las notificaciones cuelgan del usuario en cualquier perfil (V7: destinatario
        // = coalesce(id_usuario, id_paciente)), así que se borran siempre en la baja física
        usuarioRepository.eliminarNotificacionesDelUsuario(usuarioId);

        switch (perfil) {
            case MEDICO -> usuarioRepository.eliminarTurnosDelMedico(usuarioId);
            case FUNCIONARIO -> usuarioRepository.eliminarAnunciosDelFuncionario(usuarioId);
            default -> { /* el administrador no tiene otros datos asociados */ }
        }

        // find fresco: los borrados nativos limpiaron el contexto de persistencia
        Usuario aEliminar = usuarioRepository.findById(usuarioId).orElseThrow();
        UUID authId = aEliminar.getAuthId();
        usuarioRepository.delete(aEliminar);
        usuarioRepository.flush();
        if (authId != null) {
            eliminarCuentaAuthTrasCommit(authId);
        }
        return TipoBaja.FISICA;
    }

    /** RN-09: datos de terceros o clínicos que una baja física borraría. */
    private boolean tieneHistorial(Perfil perfil, Long usuarioId) {
        return switch (perfil) {
            case PACIENTE -> usuarioRepository.contarReservasDelPaciente(usuarioId) > 0;
            case MEDICO -> usuarioRepository.contarReservasEnTurnosDelMedico(usuarioId) > 0;
            case FUNCIONARIO -> usuarioRepository.contarTurnosDelFuncionario(usuarioId) > 0
                    || usuarioRepository.contarReservasEmitidasPor(usuarioId) > 0;
            default -> false;
        };
    }

    /**
     * La cuenta de Auth se elimina después del commit: {@code usuario.auth_id} referencia a
     * {@code auth.users} con ON DELETE SET NULL, así que Supabase necesita actualizar la fila de
     * usuario y esperaría (hasta el timeout) mientras esta transacción siga abierta. Un fallo del
     * servicio de autenticación no revierte la baja.
     */
    private void eliminarCuentaAuthTrasCommit(UUID authId) {
        if (TransactionSynchronizationManager.isSynchronizationActive()) {
            TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
                @Override
                public void afterCommit() {
                    supabaseAuthIntegration.eliminarCuenta(authId);
                }
            });
        } else {
            supabaseAuthIntegration.eliminarCuenta(authId);
        }
    }
}
