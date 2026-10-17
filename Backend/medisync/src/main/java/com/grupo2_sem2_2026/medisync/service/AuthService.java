package com.grupo2_sem2_2026.medisync.service;

import com.grupo2_sem2_2026.medisync.dto.CambioPasswordRequest;
import com.grupo2_sem2_2026.medisync.dto.LoginRequest;
import com.grupo2_sem2_2026.medisync.dto.ResetPasswordRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.TokenExpiradoException;
import com.grupo2_sem2_2026.medisync.exception.TokenInvalidoException;
import com.grupo2_sem2_2026.medisync.model.CanalAcceso;
import org.springframework.stereotype.Service;

/**
 * Autenticación y credenciales (RF-01 a RF-04, activación de RF-27): el backend
 * no emite tokens propios — delega en Supabase Auth y valida sus tokens para
 * determinar el rol de cada operación.
 */
@Service
public class AuthService {

    /**
     * RF-01 — CU 1.1 Iniciar Sesión: valida credenciales contra Supabase,
     * identifica el perfil y verifica el estado de la cuenta.
     *
     * @throws CredencialesInvalidasException Flujo Alt. A — mensaje genérico (RNF-09)
     * @throws CuentaNoActivadaException      Flujo Alt. B — activar desde el enlace del correo
     * @throws CuentaDadaDeBajaException      Flujo Alt. C — RN-09, derivar a la institución
     * @throws CanalNoPermitidoException      Flujo Alt. D — perfil interno desde la app móvil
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
     *
     * @throws PasswordActualIncorrectaException si la contraseña actual no coincide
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
     *
     * @throws TokenInvalidoException token inexistente o ya utilizado
     * @throws TokenExpiradoException token vencido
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
    public void activarCuenta(String tokenActivacion, String passwordNueva)
            throws TokenInvalidoException, TokenExpiradoException {
        throw new UnsupportedOperationException("Sprint 1 — RF-27 (activación de cuenta)");
    }

    /**
     * Soporte a la API REST — Validación de sesión: valida el JWT de Supabase
     * (firma y expiración) y determina el rol; invocado por el filtro de
     * seguridad en cada request.
     *
     * @throws TokenInvalidoException token malformado, revocado o de cuenta dada de baja (RN-09)
     * @throws TokenExpiradoException  token vencido
     */
    public SesionDTO validarSesion(String token) {
        throw new UnsupportedOperationException("Sprint 1 — Validación de sesión (soporte API REST)");
    }
}
