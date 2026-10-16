package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.AltaUsuarioRequest;
import com.grupo2_sem2_2026.medisync.dto.EditarPerfilRequest;
import com.grupo2_sem2_2026.medisync.dto.PerfilDTO;
import com.grupo2_sem2_2026.medisync.dto.RegistroPacienteRequest;
import com.grupo2_sem2_2026.medisync.dto.RegistroPacienteResponse;
import com.grupo2_sem2_2026.medisync.dto.ReporteImportacionDTO;
import com.grupo2_sem2_2026.medisync.dto.UsuarioDTO;
import com.grupo2_sem2_2026.medisync.dto.UsuarioFiltro;
import com.grupo2_sem2_2026.medisync.model.TipoBaja;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

/**
 * Cuentas y perfiles de usuario (RF-05, RF-07, RF-27, RF-33, RF-34): edición de
 * perfil, registro de pacientes, alta/baja de usuarios internos y búsquedas.
 * No gestiona credenciales ni sesiones (delegado en AuthService).
 */
@Service
public class UsuarioService {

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
     * RF-07 — CU 2.1 Registro de Paciente (crítico): valida la cédula contra el
     * padrón y crea la cuenta; los datos personales provienen del padrón (RN-10),
     * no del request.
     *
     * @throws DatosInvalidosException     Flujo Alt. 1 — campos inválidos o incompletos
     * @throws PacienteNoEnPadronException Flujo Alt. 2 — RN-10, no figura en la institución
     * @throws CuentaYaRegistradaException Flujo Alt. 3 — ya existe cuenta para ese paciente
     */
    public RegistroPacienteResponse registrarPaciente(RegistroPacienteRequest request) {
        throw new UnsupportedOperationException("Sprint 1 — CU 2.1 Registro de Paciente (RF-07)");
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
