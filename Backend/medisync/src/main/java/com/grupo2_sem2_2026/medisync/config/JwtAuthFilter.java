package com.grupo2_sem2_2026.medisync.config;

import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.TokenExpiradoException;
import com.grupo2_sem2_2026.medisync.exception.TokenInvalidoException;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.net.URI;
import java.util.List;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatusCode;
import org.springframework.http.MediaType;
import org.springframework.http.ProblemDetail;
import org.springframework.http.converter.json.ProblemDetailJacksonMixin;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContext;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.web.context.RequestAttributeSecurityContextRepository;
import org.springframework.security.web.context.SecurityContextRepository;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;
import tools.jackson.databind.ObjectMapper;
import tools.jackson.databind.json.JsonMapper;

/**
 * Filtro JWT de la cadena de seguridad (STUB sprint 1 — día 0): resuelve el
 * token Bearer de cada request vía {@link AuthService#validarSesion(String)}
 * (aún sin verificación de firma) y deja la autenticación en el
 * {@code SecurityContext} con el rol del perfil.
 *
 * <p>Las excepciones lanzadas dentro de un filtro de seguridad NO pasan por
 * el {@code @RestControllerAdvice}: por eso este filtro NO lanza — captura
 * {@link TokenInvalidoException} y {@link TokenExpiradoException} y escribe
 * él mismo el {@code ProblemDetail} 401 (RFC 7807,
 * {@code application/problem+json}).</p>
 *
 * <p>Flujo: sin header {@code Authorization} continúa sin autenticar (la
 * cadena decide: las rutas públicas pasan, el resto lo rechaza el entry point
 * con 401); con header que no es {@code Bearer} corta con 401; con
 * {@code Bearer} valida la sesión y autentica. El principal es el
 * {@link SesionDTO} completo (ver {@code package-info} de este paquete).</p>
 */
@Component // STUB sprint1 — lo resuelve el escaneo; la config lo registra antes de los filtros de autenticación
public class JwtAuthFilter extends OncePerRequestFilter {

    /**
     * Serializador único de los ProblemDetail 401 (RFC 7807): Jackson 3 — el
     * mapper es inmutable y thread-safe, por lo que es seguro compartirlo
     * como estático. Aplica el {@code ProblemDetailJacksonMixin} de Spring
     * (la misma serialización que usa Spring MVC). Lo usan el filtro y el
     * entry point de la config — nunca se escribe "a mano" (ver
     * {@code package-info}).
     */
    private static final ObjectMapper PROBLEM_MAPPER = JsonMapper.builder()
        .addMixIn(ProblemDetail.class, ProblemDetailJacksonMixin.class)
        .build();

    /**
     * Guarda el contexto por request (patrón recomendado de Spring Security
     * 6/7): así la autenticación sobrevive al {@code SecurityContextHolderFilter}
     * sin importar en qué posición de la cadena corra este filtro.
     */
    private final SecurityContextRepository securityContextRepository =
        new RequestAttributeSecurityContextRepository();

    private final AuthService authService;

    public JwtAuthFilter(AuthService authService) {
        this.authService = authService;
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain filterChain)
            throws ServletException, IOException {
        String authorization = request.getHeader(HttpHeaders.AUTHORIZATION);
        if (authorization == null) {
            // Sin header: continúa sin autenticar — la cadena decide (públicas pasan,
            // el resto lo rechaza el entry point con 401 problem+json).
            filterChain.doFilter(request, response);
            return;
        }
        if (!authorization.startsWith("Bearer ")) {
            escribirProblemDetail(request, response, "token-invalido",
                "La solicitud no incluye un token Bearer válido.");
            return; // corta la cadena: ya se escribió la respuesta
        }
        SesionDTO sesion; // STUB sprint1 — validación sin firma; sprint 2 (CU 1.1) con JWKS
        try {
            sesion = authService.validarSesion(authorization);
        } catch (TokenInvalidoException e) {
            escribirProblemDetail(request, response, "token-invalido", e.getMessage());
            return; // corta la cadena: ya se escribió la respuesta
        } catch (TokenExpiradoException e) {
            escribirProblemDetail(request, response, "token-expirado", e.getMessage());
            return; // corta la cadena: ya se escribió la respuesta
        }
        if (sesion == null) { // defensivo: validarSesion no debería devolver null
            escribirProblemDetail(request, response, "token-invalido",
                "No se pudo resolver la sesión con el token provisto.");
            return; // corta la cadena: ya se escribió la respuesta
        }
        // STUB sprint1 — authority del perfil del token (claim de perfil del stub);
        // principal: el SesionDTO completo (ver package-info).
        UsernamePasswordAuthenticationToken authentication = new UsernamePasswordAuthenticationToken(
            sesion, null, List.of(new SimpleGrantedAuthority("ROLE_" + sesion.perfil().name())));
        SecurityContext context = SecurityContextHolder.createEmptyContext();
        context.setAuthentication(authentication);
        securityContextRepository.saveContext(context, request, response);
        SecurityContextHolder.setContext(context);
        filterChain.doFilter(request, response);
    }

    /**
     * Única vía de serialización de los 401 (RFC 7807) del filtro y del
     * {@code AuthenticationEntryPoint} de la config: {@code ProblemDetail}
     * con {@code application/problem+json}, escrito con el
     * {@code ObjectMapper} estático de esta clase (ver {@code package-info}).
     *
     * @param tipoError slug del {@code type}: {@code https://medisync.com/errors/<slug>}
     * @param detalle   texto exacto del {@code detail} (mensaje de negocio, RNF-09)
     */
    static void escribirProblemDetail(HttpServletRequest request, HttpServletResponse response,
            String tipoError, String detalle) throws IOException {
        escribirProblemDetail(request, response, HttpServletResponse.SC_UNAUTHORIZED,
            "No autorizado", tipoError, detalle);
    }

    /**
     * Única vía de serialización de los errores de la cadena de seguridad
     * (RFC 7807): los 401 del filtro y del {@code AuthenticationEntryPoint} y
     * el 403 del {@code AccessDeniedHandler} de la config. {@code ProblemDetail}
     * con {@code application/problem+json}, escrito con el
     * {@code ObjectMapper} estático de esta clase (ver {@code package-info}).
     *
     * @param estado    código HTTP (401/403)
     * @param titulo    título por familia
     * @param tipoError slug del {@code type}: {@code https://medisync.com/errors/<slug>}
     * @param detalle   texto exacto del {@code detail} (mensaje de negocio, RNF-09)
     */
    static void escribirProblemDetail(HttpServletRequest request, HttpServletResponse response,
            int estado, String titulo, String tipoError, String detalle) throws IOException {
        ProblemDetail problema = ProblemDetail.forStatusAndDetail(HttpStatusCode.valueOf(estado), detalle);
        problema.setType(URI.create("https://medisync.com/errors/" + tipoError));
        problema.setTitle(titulo);
        problema.setInstance(URI.create(request.getRequestURI()));
        response.setStatus(estado);
        response.setContentType(MediaType.APPLICATION_PROBLEM_JSON_VALUE);
        PROBLEM_MAPPER.writeValue(response.getOutputStream(), problema);
    }
}
