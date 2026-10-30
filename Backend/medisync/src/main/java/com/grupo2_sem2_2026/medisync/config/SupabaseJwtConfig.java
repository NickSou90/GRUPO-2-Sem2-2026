package com.grupo2_sem2_2026.medisync.config;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.oauth2.core.DelegatingOAuth2TokenValidator;
import org.springframework.security.oauth2.core.OAuth2TokenValidator;
import org.springframework.security.oauth2.jose.jws.SignatureAlgorithm;
import org.springframework.security.oauth2.jwt.BadJwtException;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtClaimNames;
import org.springframework.security.oauth2.jwt.JwtClaimValidator;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtValidators;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;

import java.util.List;

/**
 * Verificación de los JWT emitidos por Supabase Auth (CU 1.1, deuda D-007).
 *
 * <p>La firma se verifica contra el JWKS público del proyecto
 * ({@code <SUPABASE_URL>/auth/v1/.well-known/jwks.json}), que Supabase publica
 * para las claves de firma asimétricas (ES256 o RS256). Además del vencimiento
 * ({@code exp}/{@code nbf}), se exige el emisor del proyecto
 * ({@code <SUPABASE_URL>/auth/v1}) y la audiencia {@value #AUDIENCIA}, que es la
 * que Supabase asigna a las sesiones de usuarios autenticados.</p>
 *
 * <p>Sin {@code SUPABASE_URL} (por ejemplo, en tests sin entorno) el decoder
 * rechaza todos los tokens en lugar de aceptarlos.</p>
 */
@Configuration
public class SupabaseJwtConfig {

    /** Audiencia de los tokens de sesión de Supabase Auth. */
    public static final String AUDIENCIA = "authenticated";

    @Bean
    JwtDecoder supabaseJwtDecoder(@Value("${SUPABASE_URL:}") String supabaseUrl) {
        if (supabaseUrl.isBlank()) {
            return token -> {
                throw new BadJwtException("La validación de tokens de Supabase no está configurada (SUPABASE_URL).");
            };
        }
        String baseUrl = supabaseUrl.endsWith("/")
                ? supabaseUrl.substring(0, supabaseUrl.length() - 1)
                : supabaseUrl;

        NimbusJwtDecoder decoder = NimbusJwtDecoder.withJwkSetUri(baseUrl + "/auth/v1/.well-known/jwks.json")
                .jwsAlgorithms(algoritmos -> {
                    algoritmos.add(SignatureAlgorithm.ES256);
                    algoritmos.add(SignatureAlgorithm.RS256);
                })
                .build();
        decoder.setJwtValidator(validadorSupabase(baseUrl));
        return decoder;
    }

    /**
     * Reglas que debe cumplir un token de Supabase además de la firma:
     * vencimiento, emisor del proyecto y audiencia de usuario autenticado.
     *
     * @param baseUrl URL del proyecto sin barra final
     */
    public static OAuth2TokenValidator<Jwt> validadorSupabase(String baseUrl) {
        return new DelegatingOAuth2TokenValidator<>(
                JwtValidators.createDefaultWithIssuer(baseUrl + "/auth/v1"),
                new JwtClaimValidator<List<String>>(JwtClaimNames.AUD,
                        audiencias -> audiencias != null && audiencias.contains(AUDIENCIA))
        );
    }
}
