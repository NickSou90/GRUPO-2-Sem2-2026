package com.grupo2_sem2_2026.medisync.config;

import jakarta.servlet.http.HttpServletResponse;
import java.util.Arrays;
import java.util.List;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;
import org.springframework.security.web.context.RequestAttributeSecurityContextRepository;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;

/**
 * Cadena de seguridad transversal de la API (día 0 — soporte a los CU del
 * sprint 1): REST stateless con JWT Bearer de Supabase, resuelto por
 * {@link JwtAuthFilter} (STUB sprint 1). Sin usuarios en memoria ni
 * UserDetailsService — los perfiles viven en el token y en BD
 * ({@code model/Perfil}); el prefijo de rutas y las justificaciones de CSRF /
 * CORS están documentadas en el {@code package-info} de este paquete.
 *
 * <p>El contexto de seguridad se guarda por request
 * ({@code RequestAttributeSecurityContextRepository}) para que la
 * autenticación seteada por el filtro sobreviva al
 * {@code SecurityContextHolderFilter} en cualquier posición de la cadena
 * (patrón recomendado de Spring Security 6/7 para APIs stateless).</p>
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
     * SecurityFilterChain (estilo Boot 4 generación 4): bean único, sin
     * {@code WebSecurityConfigurerAdapter} (ya no existe).
     */
    @Bean
    SecurityFilterChain securityFilterChain(HttpSecurity http, JwtAuthFilter jwtAuthFilter) throws Exception {
        http.csrf(AbstractHttpConfigurer::disable)
            .cors(cors -> cors.configurationSource(corsConfigurationSource()))
            .sessionManagement(session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
            .securityContext(context -> context
                .securityContextRepository(new RequestAttributeSecurityContextRepository()))
            .authorizeHttpRequests(auth -> auth
                // 🌐 públicas (informe 006) — las 5 exactas: registro (CU 2.1) + auth de sprint 2
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/pacientes/registro").permitAll()
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/auth/login").permitAll()
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/auth/recuperar-password").permitAll()
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/auth/restablecer-password").permitAll()
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/auth/activar-cuenta").permitAll()
                // usuarios — POST internos declarado antes de los patrones de /usuarios/*
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/usuarios/internos").hasRole("ADMINISTRADOR")
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/usuarios").hasAnyRole("ADMINISTRADOR", "FUNCIONARIO")
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/usuarios/*").hasAnyRole("ADMINISTRADOR", "FUNCIONARIO")
                // regla fina de pertenencia (cada usuario su perfil) es del service
                .requestMatchers(HttpMethod.PUT, API_PREFIX + "/usuarios/*").authenticated()
                .requestMatchers(HttpMethod.DELETE, API_PREFIX + "/usuarios/*").hasRole("ADMINISTRADOR")
                // pacientes
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/pacientes").hasAnyRole("ADMINISTRADOR", "FUNCIONARIO")
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/pacientes").hasAnyRole("ADMINISTRADOR", "FUNCIONARIO", "MEDICO")
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/pacientes/*").hasAnyRole("ADMINISTRADOR", "FUNCIONARIO", "MEDICO")
                // catálogo (especialidades + consultorios)
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/especialidades").hasRole("ADMINISTRADOR")
                .requestMatchers(HttpMethod.PATCH, API_PREFIX + "/especialidades/*/pase-previo").hasRole("ADMINISTRADOR")
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/consultorios").hasRole("ADMINISTRADOR")
                // reservas — emisión y orden por identificadorOrden (PLAN §7)
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/reservas").hasRole("PACIENTE")
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/reservas").hasAnyRole("PACIENTE", "FUNCIONARIO")
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/reservas/*").hasAnyRole("PACIENTE", "FUNCIONARIO")
                .requestMatchers(HttpMethod.DELETE, API_PREFIX + "/reservas/*").hasRole("PACIENTE")
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/reservas/*/emision").hasRole("FUNCIONARIO")
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/reservas/*/orden.pdf").hasRole("FUNCIONARIO")
                // pases
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/pases").hasRole("PACIENTE")
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/pases").hasRole("MEDICO")
                // turnos — /turnos/mios antes de los patrones de /turnos*
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/turnos").hasRole("FUNCIONARIO")
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/turnos/mios").hasRole("MEDICO")
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/turnos/{id}/pacientes").hasAnyRole("MEDICO", "FUNCIONARIO")
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/turnos/*/suspension/*").hasRole("FUNCIONARIO")
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/turnos/*/habilitacion").hasRole("FUNCIONARIO")
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/turnos").authenticated()
                // consultas — acceso por pertenencia (service) para GET /{id}
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/consultas").hasRole("MEDICO")
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/consultas/*").hasAnyRole("MEDICO", "PACIENTE")
                .requestMatchers(HttpMethod.PATCH, API_PREFIX + "/consultas/*/realizada").hasRole("MEDICO")
                // historia clínica
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/historia-clinica/mia").hasRole("PACIENTE")
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/historia-clinica/pacientes/*").hasRole("MEDICO")
                // anuncios
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/anuncios").hasAnyRole("FUNCIONARIO", "ADMINISTRADOR")
                // estadísticas, imports, notificaciones y backups
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/estadisticas/**").hasRole("ADMINISTRADOR")
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/imports/*").hasRole("ADMINISTRADOR")
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/notificaciones").hasRole("PACIENTE")
                .requestMatchers(HttpMethod.PATCH, API_PREFIX + "/notificaciones/*/leida").hasRole("PACIENTE")
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/backups").hasRole("ADMINISTRADOR")
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/backups").hasRole("ADMINISTRADOR")
                // auth restantes — session es el bootstrap del frontend (consume el stub)
                .requestMatchers(HttpMethod.GET, API_PREFIX + "/auth/session").authenticated()
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/auth/logout").authenticated()
                .requestMatchers(HttpMethod.POST, API_PREFIX + "/auth/cambiar-password").authenticated()
                .anyRequest().authenticated())
            .exceptionHandling(excepciones -> excepciones
                .authenticationEntryPoint((request, response, sinAutenticar) ->
                    // 401 RFC 7807 — serializado por el helper único del filtro (ver package-info)
                    JwtAuthFilter.escribirProblemDetail(request, response, "acceso-no-autorizado",
                        "Se requiere un token Bearer válido."))
                .accessDeniedHandler((request, response, rolInsuficiente) ->
                    // 403 RFC 7807 (rol insuficiente en la matriz de rutas) — mismo helper único del filtro
                    JwtAuthFilter.escribirProblemDetail(request, response, HttpServletResponse.SC_FORBIDDEN,
                        "Acceso prohibido", "acceso-prohibido",
                        "El rol del token no permite esta operación.")))
            .addFilterBefore(jwtAuthFilter, UsernamePasswordAuthenticationFilter.class);
        return http.build();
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
