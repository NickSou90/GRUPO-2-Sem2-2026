package com.grupo2_sem2_2026.medisync.integration;

import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import org.springframework.stereotype.Component;

/**
 * Puente con el servicio de autenticación externo (Supabase Auth, Documento
 * de Arquitectura §3.3). Responsable de la validación de sesión y del enlace
 * de activación de cuentas; implementación pendiente del wiring.
 */
@Component
public class SupabaseAuthIntegration {

    /**
     * Soporte RF-07 — CU 2.1 Registro de Paciente: crea la cuenta en Supabase
     * con el correo y la contraseña definidos por el paciente.
     */
    public String registrarCuenta(String email, String password) {
        throw new UnsupportedOperationException("Sprint 1 — RF-07");
    }

    /**
     * Soporte RF-27 — CU 3.3 Alta de Usuarios: crea la cuenta interna sin
     * contraseña y devuelve el enlace de activación de un solo uso; la cuenta
     * queda inactiva (activo=false) hasta que el usuario la active.
     */
    public String crearCuentaSinPassword(String email) {
        throw new UnsupportedOperationException("Sprint 1 — RF-27");
    }

    /**
     * Soporte a AuthService.validarSesion — valida el JWT de Supabase (firma
     * y expiración) y arma la sesión con el perfil del usuario.
     */
    public SesionDTO validarToken(String supabaseToken) {
        throw new UnsupportedOperationException("Sprint 1 — soporte AuthService.validarSesion");
    }
}
