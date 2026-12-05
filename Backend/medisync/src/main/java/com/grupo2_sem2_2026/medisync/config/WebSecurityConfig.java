package com.grupo2_sem2_2026.medisync.config;

import com.grupo2_sem2_2026.medisync.service.AuthService;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.util.Arrays;
import java.util.List;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpMethod;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.core.AuthenticationException;
import org.springframework.security.oauth2.core.OAuth2AuthenticationException;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.server.resource.web.BearerTokenResolver;
import org.springframework.security.oauth2.server.resource.web.DefaultBearerTokenResolver;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;

/**
 * Cadena de seguridad transversal de la API (día 0 — soporte a los CU del
 * sprint 1): REST stateless con JWT Bearer de Supabase, resuelto por el
 * resource server de Spring Security (CU 1.1): el token se verifica una sola
 * vez por request, dentro de la cadena. Sin usuarios en memoria ni
 * UserDetailsService — los perfiles viven en BD ({@code model/Perfil}); el
 * prefijo de rutas y las justificaciones de CSRF / CORS están documentadas en
 * el {@code package-info} de este paquete.
 */
@Configuration
@EnableWebSecurity
public class WebSecurityConfig {

    /**
     * Prefijo de todas las rutas de la API. Deuda: P2 decide el día 1 si pasa
     * a {@code /api/v1}; el cambio se hace en este único lugar.
     */
    public static final String API_PREFIX = "/api";

    /**
     * 🌐 Rutas públicas (informe 006), todas {@code POST}: registro (CU 2.1) y
     * autenticación. En ellas además se ignora el header {@code Authorization},
     * para que un token vencido guardado en el cliente no impida, por ejemplo,
     * volver a iniciar sesión.
     */
    static final List<String> RUTAS_PUBLICAS_POST = List.of(
        API_PREFIX + "/pacientes/registro",
        API_PREFIX + "/auth/login",
        API_PREFIX + "/auth/recuperar-password",
        API_PREFIX + "/auth/restablecer-password",
        API_PREFIX + "/auth/activar-cuenta",
        API_PREFIX + "/contacto"
    );

    /**
     * SecurityFilterChain (estilo Boot 4 generación 4): bean único, sin
     * {@code WebSecurityConfigurerAdapter} (ya no existe).
     */
    @Bean
    SecurityFilterChain securityFilterChain(HttpSecurity http, JwtDecoder supabaseJwtDecoder,
            AuthService authService) throws Exception {
        http.csrf(AbstractHttpConfigurer::disable)
            .cors(cors -> cors.configurationSource(corsConfigurationSource()))
            .sessionManagement(session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
            // resource server de Spring: lee el Bearer, verifica el JWT de Supabase (SupabaseJwtConfig)
            // y arma la autenticación con el perfil de la cuenta (SesionJwtAuthenticationConverter)
            .oauth2ResourceServer(resourceServer -> resourceServer
                .bearerTokenResolver(WebSecurityConfig::tokenBearerSiNoEsRutaPublica)
                .jwt(jwt -> jwt
                    .decoder(supabaseJwtDecoder)
                    .jwtAuthenticationConverter(new SesionJwtAuthenticationConverter(authService)))
                .authenticationEntryPoint(WebSecurityConfig::responderNoAutenticado)
                .accessDeniedHandler(WebSecurityConfig::responderRolInsuficiente))
            .authorizeHttpRequests(auth -> auth
                // 🌐 públicas: registro (CU 2.1), autenticación y formulario de contacto
                .requestMatchers(HttpMethod.POST, RUTAS_PUBLICAS_POST.toArray(String[]::new)).permitAll()
                // usuarios — POST internos declarado antes de los patrones de /usuarios/*
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/usuarios/internos").hasRole("ADMINISTRADOR")
                // reenvío del enlace de activación (D-024)
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/usuarios/*/reenviar-activacion").hasRole("ADMINISTRADOR")
                // perfil propio (RF-05): declarado antes de GET /usuarios/*, que es solo de gestión
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/usuarios/perfil").authenticated()
                // foto de perfil propia: cualquier rol autenticado, siempre sobre su propio usuario
                .requestMatchers(API_PREFIX + "/usuarios/perfil/foto").authenticated()
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/usuarios").hasRole("ADMINISTRADOR")
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/usuarios/*").hasAnyRole("ADMINISTRADOR", "FUNCIONARIO")
                // regla fina de pertenencia (cada usuario su perfil) es del service
                .requestMatchers(HttpMethod.PUT, API_PREFIX + "/usuarios/*").authenticated()
                .requestMatchers(HttpMethod.DELETE, API_PREFIX + "/usuarios/*").hasRole("ADMINISTRADOR")
                // pacientes
                // política de privacidad del paciente (V20): antes de GET /pacientes/*, que es del personal
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/pacientes/privacidad").hasRole("PACIENTE")
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/pacientes/privacidad/aceptacion").hasRole("PACIENTE")
                // alta en el padrón: único actor del CU 3.2 es el administrador
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/pacientes").hasRole("ADMINISTRADOR")
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/pacientes").hasAnyRole("ADMINISTRADOR", "FUNCIONARIO", "MEDICO")
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/pacientes/*").hasAnyRole("ADMINISTRADOR", "FUNCIONARIO", "MEDICO")
                // catálogo (especialidades + consultorios)
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/especialidades").hasRole("ADMINISTRADOR")
                .requestMatchers(HttpMethod.PATCH, API_PREFIX + "/especialidades/*/pase-previo").hasRole("ADMINISTRADOR")
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/consultorios").hasRole("ADMINISTRADOR")
                // reservas — emisión y orden por identificadorOrden (PLAN §7)
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/reservas").hasRole("PACIENTE")
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/reservas").hasAnyRole("PACIENTE", "FUNCIONARIO")
                // búsqueda de ventanilla (CU 4.3): declarada antes de GET /reservas/*
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/reservas/pendientes-emision").hasRole("FUNCIONARIO")
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/reservas/*").hasAnyRole("PACIENTE", "FUNCIONARIO")
                .requestMatchers(HttpMethod.DELETE, API_PREFIX + "/reservas/*").hasRole("PACIENTE")
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/reservas/*/emision").hasRole("FUNCIONARIO")
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/reservas/*/emitir").hasRole("FUNCIONARIO")
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/reservas/*/orden.pdf").hasRole("FUNCIONARIO")
                // pases
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/pases").hasRole("PACIENTE")
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/pases").hasRole("MEDICO")
                // turnos — /turnos/mios antes de los patrones de /turnos*
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/turnos").hasRole("FUNCIONARIO")
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/turnos/mios").hasRole("MEDICO")
                // listado general de gestión (Suspender/Habilitar turno)
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/turnos/todos").hasRole("FUNCIONARIO")
                // CU 2.2: turnos reservables y su agenda, para cualquier sesión (como GET /turnos)
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/turnos/habilitados").authenticated()
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/turnos/agenda").authenticated()
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/turnos/{id}/pacientes").hasAnyRole("MEDICO", "FUNCIONARIO")
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/turnos/*/suspension/*").hasRole("FUNCIONARIO")
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/turnos/*/habilitacion").hasRole("FUNCIONARIO")
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/turnos").authenticated()
                // consultas — acceso por pertenencia (service) para GET /{id}
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/consultas").hasRole("MEDICO")
                // antes de /consultas/*: si no, esa regla (que admite PACIENTE) la atraparía
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/consultas/pendientes").hasRole("MEDICO")
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/consultas/realizadas").hasRole("MEDICO")
                .requestMatchers(API_PREFIX + "/consultas/*/pases").hasRole("MEDICO")
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/consultas/*").hasAnyRole("MEDICO", "PACIENTE")
                // historia clínica
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/historia-clinica/mia").hasRole("PACIENTE")
                // registro de accesos (V19): el paciente ve quién consultó su historia; el administrador, todo
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/historia-clinica/mia/accesos").hasRole("PACIENTE")
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/historia-clinica/accesos").hasRole("ADMINISTRADOR")
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/historia-clinica/pacientes/*").hasRole("MEDICO")
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/historia-clinica/pacientes/*/antecedentes").hasRole("MEDICO")
                // anuncios
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/anuncios").permitAll()
                // RF-19: solo el funcionario publica (la tabla anuncio exige un funcionario como autor)
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/anuncios").hasRole("FUNCIONARIO")
                .requestMatchers(HttpMethod.PUT, API_PREFIX + "/anuncios/*").hasRole("FUNCIONARIO")
                .requestMatchers(HttpMethod.DELETE, API_PREFIX + "/anuncios/*").hasRole("FUNCIONARIO")
                // estadísticas, altas masivas por CSV y notificaciones
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/estadisticas/**").hasRole("ADMINISTRADOR")
                // listado de auditoría (V5): quién cambió qué; solo el administrador
                .requestMatchers(API_PREFIX + "/auditoria/**").hasRole("ADMINISTRADOR")
                // todo lo que cuelga de /altaMasiva (formatos e importaciones) es solo del administrador
                .requestMatchers(API_PREFIX + "/altaMasiva/**").hasRole("ADMINISTRADOR")
                // registro/baja del token FCM del dispositivo (RNF-10 · canal push, app móvil)
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/notificaciones/dispositivos").hasRole("PACIENTE")
                .requestMatchers(HttpMethod.DELETE, API_PREFIX + "/notificaciones/dispositivos").hasRole("PACIENTE")
                // notificaciones de la interfaz (campana): cada usuario ve solo las suyas
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/notificaciones").authenticated()
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/notificaciones/no-leidas").authenticated()
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/notificaciones/leidas").authenticated()
                .requestMatchers(HttpMethod.DELETE, API_PREFIX + "/notificaciones").authenticated()
                .requestMatchers(HttpMethod.DELETE, API_PREFIX + "/notificaciones/*").authenticated()
                // auth restantes — session es el bootstrap del frontend
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/auth/session").authenticated()
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/auth/logout").authenticated()
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/auth/cambiar-password").authenticated()
                // verificación en dos pasos (incluye GET /auth/dos-pasos): cada perfil, para sí mismo
                .requestMatchers(API_PREFIX + "/auth/dos-pasos/**").authenticated()
                .anyRequest().authenticated())
            .exceptionHandling(excepciones -> excepciones
                .authenticationEntryPoint(WebSecurityConfig::responderNoAutenticado)
                .accessDeniedHandler(WebSecurityConfig::responderRolInsuficiente));
        return http.build();
    }

    /**
     * 401 RFC 7807 con el header {@code WWW-Authenticate} de RFC 6750. El slug
     * distingue la falta de token, el token vencido y el token inválido (firma,
     * emisor o audiencia incorrectos, sesión cerrada o cuenta no activa).
     */
    private static void responderNoAutenticado(HttpServletRequest request, HttpServletResponse response,
            AuthenticationException excepcion) throws IOException {
        if (excepcion instanceof OAuth2AuthenticationException) {
            boolean vencido = excepcion.getMessage() != null
                && excepcion.getMessage().toLowerCase().contains("expired");
            String detalle = excepcion instanceof SesionJwtAuthenticationConverter.SesionNoValidaException sesion
                ? sesion.getDetalle()
                : vencido ? "El token de sesión está vencido." : "El token de sesión no es válido.";
            response.setHeader(HttpHeaders.WWW_AUTHENTICATE, "Bearer error=\"invalid_token\"");
            RespuestaErrorSeguridad.escribir(request, response, HttpServletResponse.SC_UNAUTHORIZED,
                "No autorizado", vencido ? "token-expirado" : "token-invalido", detalle);
            return;
        }
        response.setHeader(HttpHeaders.WWW_AUTHENTICATE, "Bearer");
        RespuestaErrorSeguridad.escribir(request, response, HttpServletResponse.SC_UNAUTHORIZED,
            "No autorizado", "acceso-no-autorizado", "Se requiere un token Bearer válido.");
    }

    private static final BearerTokenResolver LECTOR_BEARER = new DefaultBearerTokenResolver();

    private static String tokenBearerSiNoEsRutaPublica(HttpServletRequest request) {
        boolean publica = HttpMethod.POST.matches(request.getMethod())
            && RUTAS_PUBLICAS_POST.contains(request.getRequestURI().substring(request.getContextPath().length()));
        return publica ? null : LECTOR_BEARER.resolve(request);
    }

    /** 403 RFC 7807: el perfil de la sesión no está habilitado en la matriz de rutas. */
    private static void responderRolInsuficiente(HttpServletRequest request, HttpServletResponse response,
            AccessDeniedException excepcion) throws IOException {
        RespuestaErrorSeguridad.escribir(request, response, HttpServletResponse.SC_FORBIDDEN,
            "Acceso prohibido", "acceso-prohibido", "El rol del token no permite esta operación.");
    }

    /**
     * CORS de la API: en desarrollo {@code http://localhost:3000}; en
     * producción la lista de orígenes se toma de la variable de entorno
     * {@code MEDISYNC_CORS_ORIGINS} (separada por comas). Métodos
     * GET/POST/PUT/PATCH/DELETE/OPTIONS, headers {@code *} (incluye
     * Authorization) y sin credenciales (el token viaja en el header, no en
     * cookies).
     */
    @Bean
    CorsConfigurationSource corsConfigurationSource() {
        CorsConfiguration cors = new CorsConfiguration();
        cors.setAllowedOrigins(origenesPermitidos());
        cors.setAllowedMethods(List.of("GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"));
        cors.setAllowedHeaders(List.of("*"));
        cors.setAllowCredentials(false);
        UrlBasedCorsConfigurationSource fuente = new UrlBasedCorsConfigurationSource();
        fuente.registerCorsConfiguration("/**", cors);
        return fuente;
    }

    private static List<String> origenesPermitidos() {
        String variable = System.getenv("MEDISYNC_CORS_ORIGINS");
        if (variable == null || variable.isBlank()) {
            return List.of("http://localhost:3000"); // desarrollo
        }
        List<String> origenes = Arrays.stream(variable.split(","))
            .map(String::trim)
            .filter(origen -> !origen.isBlank())
            .toList();
        return origenes.isEmpty() ? List.of("http://localhost:3000") : List.copyOf(origenes);
    }
}
