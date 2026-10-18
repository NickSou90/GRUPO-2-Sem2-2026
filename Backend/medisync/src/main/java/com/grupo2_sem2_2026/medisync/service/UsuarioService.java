package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.AltaUsuarioRequest;
import com.grupo2_sem2_2026.medisync.dto.EditarPerfilRequest;
import com.grupo2_sem2_2026.medisync.dto.PerfilDTO;
import com.grupo2_sem2_2026.medisync.dto.RegistroPacienteRequest;
import com.grupo2_sem2_2026.medisync.dto.RegistroPacienteResponse;
import com.grupo2_sem2_2026.medisync.dto.ReporteImportacionDTO;
import com.grupo2_sem2_2026.medisync.dto.UsuarioDTO;
import com.grupo2_sem2_2026.medisync.dto.UsuarioFiltro;
import com.grupo2_sem2_2026.medisync.exception.CuentaYaRegistradaException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.PacienteInexistenteException;
import com.grupo2_sem2_2026.medisync.integration.SupabaseAuthIntegration;
import com.grupo2_sem2_2026.medisync.model.Paciente;
import com.grupo2_sem2_2026.medisync.model.TipoBaja;
import com.grupo2_sem2_2026.medisync.repository.PacienteRepository;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import java.util.regex.Pattern;

/**
 * Cuentas y perfiles de usuario (RF-05, RF-07, RF-27, RF-33, RF-34): edición de
 * perfil, registro de pacientes, alta/baja de usuarios internos y búsquedas.
 * No gestiona credenciales ni sesiones (delegado en AuthService).
 */
@Service
public class UsuarioService {

    private static final Pattern CI_PATTERN = Pattern.compile("\\d{7,8}");
    private static final Pattern EMAIL_PATTERN = Pattern.compile("^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$");

    private final PacienteRepository pacienteRepository;
    private final UsuarioRepository usuarioRepository;
    private final SupabaseAuthIntegration supabaseAuthIntegration;

    public UsuarioService(
            PacienteRepository pacienteRepository,
            UsuarioRepository usuarioRepository,
            SupabaseAuthIntegration supabaseAuthIntegration
    ) {
        this.pacienteRepository = pacienteRepository;
        this.usuarioRepository = usuarioRepository;
        this.supabaseAuthIntegration = supabaseAuthIntegration;
    }

    /** Soporte RF-05 — datos del perfil del usuario autenticado (precarga del formulario). */
    public PerfilDTO obtenerPerfil(String token) {
        throw new UnsupportedOperationException("Sprint 1 — RF-05 (perfil autenticado)");
    }

    /**
     * RF-05 — Editar datos personales del perfil; nunca modifica credenciales.
     *
     * @throws DatosInvalidosException si algún campo tiene formato inválido
     */
    public PerfilDTO editarPerfil(String token, EditarPerfilRequest request) {
        throw new UnsupportedOperationException("Sprint 1 — RF-05");
    }

    /**
     * RF-07 — CU 2.1 Registro de Paciente (crítico): valida la CI contra el
     * padrón y crea la cuenta; los datos personales provienen del padrón (RN-10),
     * no del request.
     *
     * @throws DatosInvalidosException     Flujo Alt. 1 — campos inválidos o incompletos
     * @throws PacienteInexistenteException Flujo Alt. 2 — no figura en el padrón
     * @throws CuentaYaRegistradaException Flujo Alt. 3 — ya existe cuenta para ese paciente
     */
    public RegistroPacienteResponse registrarPaciente(RegistroPacienteRequest request) {
        if (request == null) {
            throw new DatosInvalidosException("Los datos de registro son obligatorios.");
        }

        String ci = request.cedula() == null ? null : request.cedula().trim();
        String email = request.email() == null ? null : request.email().trim();
        String password = request.password();
        validarDatosRegistro(ci, email, password);

        Paciente paciente = pacienteRepository.buscarPorCi(ci)
                .orElseThrow(() -> new PacienteInexistenteException(
                        "La cédula no corresponde a un paciente del padrón."
                ));
        // El padrón y la cuenta comparten la entidad Usuario: registrado evita
        // considerar al propio registro del padrón como una cuenta duplicada por CI.
        if (paciente.isRegistrado()) {
            throw new CuentaYaRegistradaException("El paciente ya tiene una cuenta registrada.");
        }
        if (usuarioRepository.existsByEmail(email)) {
            throw new CuentaYaRegistradaException("El correo ya está asociado a una cuenta.");
        }

        paciente.setAuthId(supabaseAuthIntegration.registrarCuenta(email, password));

        paciente.setCorreo(email);
        paciente.setActivo(true);
        paciente.setRegistrado(true);
        Paciente pacienteRegistrado = usuarioRepository.save(paciente);
        if (pacienteRegistrado == null || pacienteRegistrado.getId() == null) {
            throw new IllegalStateException("No se pudo persistir el registro del paciente.");
        }

        return new RegistroPacienteResponse(
                pacienteRegistrado.getId(),
                pacienteRegistrado.getNombre(),
                pacienteRegistrado.getApellido(),
                pacienteRegistrado.getCorreo()
        );
    }

    private void validarDatosRegistro(String ci, String email, String password) {
        if (ci == null || !CI_PATTERN.matcher(ci).matches()) {
            throw new DatosInvalidosException("La cédula debe contener 7 u 8 dígitos.");
        }
        if (email == null || email.length() > 254 || !EMAIL_PATTERN.matcher(email).matches()) {
            throw new DatosInvalidosException("El correo electrónico no es válido.");
        }
        if (password == null || password.isBlank()) {
            throw new DatosInvalidosException("La contraseña es obligatoria.");
        }
    }

    /**
     * RF-27 — CU 3.3 Alta de Usuarios, individual (crítico): crea la cuenta sin
     * contraseña; Supabase genera el enlace de activación y se notifica por
     * correo. Orquestación (Flujo Alt. D): primero Supabase, después persistencia.
     *
     * @throws DatosInvalidosException       Flujo Alt. A — incl. falta de especialidad para médico
     * @throws CorreoFueraDeDominioException Flujo Alt. B — RN-07, dominio institucional
     * @throws UsuarioDuplicadoException     Flujo Alt. C — cédula o correo ya existentes
     * @throws FallaServicioAuthException    Flujo Alt. D — falla Supabase, no se registra nada
     */
    public UsuarioDTO darAltaUsuario(AltaUsuarioRequest request) {
        throw new UnsupportedOperationException("Sprint 1 — CU 3.3 Alta de Usuarios (RF-27)");
    }

    /**
     * RF-27 — CU 3.6 alta masiva de usuarios por CSV: delega en CsvImportService;
     * no es todo-o-nada (se registran las filas válidas).
     *
     * @throws ArchivoInvalidoException Flujo Alt. A — no es CSV, vacío o encabezado incorrecto
     */
    public ReporteImportacionDTO importarUsuariosCsv(MultipartFile archivoCsv) {
        throw new UnsupportedOperationException("Sprint 1 — CU 3.6 Importación Masiva CSV (RF-27)");
    }

    /** RF-33 — Listar y buscar usuarios: filtros combinables, orden asc/desc y paginación. */
    public Page<UsuarioDTO> listarUsuarios(UsuarioFiltro filtro, Pageable pageable) {
        throw new UnsupportedOperationException("Sprint 1 — RF-33");
    }

    /**
     * RF-34 — Dar de baja un usuario de cualquier tipo: con reservas, turnos u
     * órdenes asociados → baja lógica (RN-09, preserva historial); sin datos
     * asociados → eliminación física.
     *
     * @throws UsuarioInexistenteException si no existe el usuario
     */
    public TipoBaja darBajaUsuario(Long usuarioId) {
        throw new UnsupportedOperationException("Sprint 1 — RF-34");
    }
}
