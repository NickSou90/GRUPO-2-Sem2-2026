package com.grupo2_sem2_2026.medisync.config;

import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.TokenInvalidoException;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import java.util.List;
import org.springframework.core.convert.converter.Converter;
import org.springframework.security.authentication.AbstractAuthenticationToken;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.server.resource.InvalidBearerTokenException;

/**
 * Convierte el JWT de Supabase, ya verificado por el resource server (firma,
 * emisor, audiencia y expiración), en la autenticación de MediSync: el
 * principal es el {@link SesionDTO} de la cuenta y la authority es
 * {@code ROLE_<perfil>}, que es lo que evalúa la matriz de rutas de
 * {@link WebSecurityConfig}.
 *
 * <p>Las reglas de sesión válida (sesión de Supabase abierta, cuenta activa)
 * son las de {@link AuthService#sesionAutenticada(Jwt)}; si no se cumplen, la
 * cadena responde 401 con el detalle de {@link SesionNoValidaException}.</p>
 *
 * <p>Se declara como bean en {@link WebSecurityConfig} y no como
 * {@code @Component}: al ser un {@link Converter}, Spring MVC lo registraría
 * también como conversor de tipos.</p>
 */
public class SesionJwtAuthenticationConverter implements Converter<Jwt, AbstractAuthenticationToken> {

    private final AuthService authService;

    public SesionJwtAuthenticationConverter(AuthService authService) {
        this.authService = authService;
    }

    @Override
    public AbstractAuthenticationToken convert(Jwt jwt) {
        SesionDTO sesion;
        try {
            sesion = authService.sesionAutenticada(jwt);
        } catch (TokenInvalidoException sesionNoValida) {
            throw new SesionNoValidaException(sesionNoValida.getMessage());
        }
        return UsernamePasswordAuthenticationToken.authenticated(
                sesion, null, List.of(new SimpleGrantedAuthority("ROLE_" + sesion.perfil().name()))
        );
    }

    /**
     * Token con firma válida cuya sesión o cuenta ya no autentican. El
     * {@code detail} en español se guarda aparte: Spring Security reemplaza la
     * descripción del error por un texto genérico cuando tiene caracteres
     * fuera del charset de RFC 6750 (por ejemplo, tildes).
     */
    static class SesionNoValidaException extends InvalidBearerTokenException {

        private final String detalle;

        SesionNoValidaException(String detalle) {
            super("La sesion no es valida");
            this.detalle = detalle;
        }

        String getDetalle() {
            return detalle;
        }
    }
}
