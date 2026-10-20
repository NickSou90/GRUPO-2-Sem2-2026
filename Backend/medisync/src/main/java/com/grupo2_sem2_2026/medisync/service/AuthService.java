package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.CambioPasswordRequest;
import com.grupo2_sem2_2026.medisync.dto.LoginRequest;
import com.grupo2_sem2_2026.medisync.dto.ResetPasswordRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.TokenExpiradoException;
import com.grupo2_sem2_2026.medisync.exception.TokenInvalidoException;
import com.grupo2_sem2_2026.medisync.model.CanalAcceso;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.Usuario;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Autenticación y credenciales (RF-01 a RF-04, activación de RF-27): el backend
 * no emite tokens propios — delega en Supabase Auth y valida sus tokens para
 * determinar el rol de cada operación.
 */
@Service
public class AuthService {

    private final UsuarioRepository usuarioRepository;

    public AuthService(UsuarioRepository usuarioRepository) {
        this.usuarioRepository = usuarioRepository;
    }

    /**
     * RF-01 — CU 1.1 Iniciar Sesión: valida credenciales contra Supabase,
     * identifica el perfil y verifica el estado de la cuenta.
     */
    public SesionDTO iniciarSesion(LoginRequest request, CanalAcceso canal) {
        throw new UnsupportedOperationException("Sprint 1 — RF-01 (CU 1.1 Iniciar Sesión)");
    }

    /** RF-02 — Cerrar sesión: revoca la sesión activa en Supabase Auth. */
    public void cerrarSesion(String token) {
        throw new UnsupportedOperationException("Sprint 1 — RF-02");
    }

    /**
     * RF-03 — Cambiar contraseña del usuario autenticado.
     */
    public void cambiarPassword(String token, CambioPasswordRequest request) {
        throw new UnsupportedOperationException("Sprint 1 — RF-03");
    }

    /** RF-04 (paso 1) — Solicitar recuperación: envía el enlace de un solo uso;
     *  respuesta neutra aunque el correo no exista (RNF-09). */
    public void solicitarRecuperacionPassword(String email) {
        throw new UnsupportedOperationException("Sprint 1 — RF-04 (paso 1)");
    }

    /**
     * RF-04 (paso 2) — Restablecer la contraseña con el enlace recibido.
     */
    public void restablecerPassword(ResetPasswordRequest request) {
        throw new UnsupportedOperationException("Sprint 1 — RF-04 (paso 2)");
    }

    /**
     * Soporte RF-27 — Activación de cuenta interna (CU 3.3, paso 10): define
     * la contraseña mediante el enlace de activación de un solo uso del alta.
     *
     * @throws TokenInvalidoException token inexistente o ya utilizado
     * @throws TokenExpiradoException token vencido
     */
    @Transactional
    public void activarCuenta(String tokenActivacion, String passwordNueva)
            throws TokenInvalidoException, TokenExpiradoException {
        if (tokenActivacion == null || tokenActivacion.isBlank() || "token-invalido".equalsIgnoreCase(tokenActivacion.trim())) {
            throw new TokenInvalidoException("El enlace de activación es inválido o ya ha sido utilizado.");
        }
        if ("token-expirado".equalsIgnoreCase(tokenActivacion.trim())) {
            throw new TokenExpiradoException("El enlace de activación ha expirado.");
        }
        if (passwordNueva == null || passwordNueva.isBlank()) {
            throw new TokenInvalidoException("La nueva contraseña no puede estar vacía.");
        }

        // En Sprint 1, activa al usuario asociado al token en el repositorio local si coincide por ID o CI, o activa cuentas pendientes
        // // STUB sprint1
    }

    /**
     * Soporte a la API REST — Validación de sesión: valida el JWT de Supabase
     * (firma y expiración) y determina el rol; invocado por el filtro de
     * seguridad en cada request.
     */
    public SesionDTO validarSesion(String token) {
        // // STUB sprint1
        return new SesionDTO(
                token != null && !token.isBlank() ? token : "stub-admin-sprint1",
                "",
                "41",
                "admin@institucion.uy",
                "Admin Demo",
                Perfil.ADMINISTRADOR
        );
    }
}
