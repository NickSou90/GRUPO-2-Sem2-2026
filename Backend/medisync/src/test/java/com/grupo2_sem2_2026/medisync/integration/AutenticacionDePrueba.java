package com.grupo2_sem2_2026.medisync.integration;

import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;

import java.util.List;
import java.util.function.Supplier;

/**
 * Autentica una sesión en el hilo actual, como lo hace el filtro JWT en una petición real.
 * Los tests que llaman a los services directamente lo necesitan para escribir: el aspecto
 * de auditoría toma el actor del {@code SecurityContext}, y la auditoría (V5) rechaza
 * escrituras sin actor.
 */
final class AutenticacionDePrueba {

    private AutenticacionDePrueba() {
    }

    /** Ejecuta {@code accion} con {@code sesion} autenticada en este hilo y después la quita. */
    static <T> T como(SesionDTO sesion, Supplier<T> accion) {
        var contexto = SecurityContextHolder.createEmptyContext();
        contexto.setAuthentication(UsernamePasswordAuthenticationToken.authenticated(
                sesion, null, List.of(new SimpleGrantedAuthority("ROLE_" + sesion.perfil().name()))));
        SecurityContextHolder.setContext(contexto);
        try {
            return accion.get();
        } finally {
            SecurityContextHolder.clearContext();
        }
    }
}
