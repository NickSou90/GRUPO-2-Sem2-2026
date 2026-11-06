package com.grupo2_sem2_2026.medisync.integration;

import static org.assertj.core.api.Assertions.assertThat;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.header;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.method;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.requestTo;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withBadRequest;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withNoContent;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withStatus;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withServerError;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withSuccess;

import com.grupo2_sem2_2026.medisync.config.SupabaseJwtConfig;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.CredencialesInvalidasException;
import com.grupo2_sem2_2026.medisync.exception.CuentaNoActivadaException;
import com.grupo2_sem2_2026.medisync.exception.CuentaYaRegistradaException;
import com.grupo2_sem2_2026.medisync.exception.FallaServicioAuthException;
import com.nimbusds.jose.JOSEException;
import com.nimbusds.jose.JWSAlgorithm;
import com.nimbusds.jose.JWSHeader;
import com.nimbusds.jose.crypto.RSASSASigner;
import com.nimbusds.jose.jwk.RSAKey;
import com.nimbusds.jose.jwk.gen.RSAKeyGenerator;
import com.nimbusds.jwt.JWTClaimsSet;
import com.nimbusds.jwt.SignedJWT;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.Date;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpMethod;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.security.oauth2.jose.jws.SignatureAlgorithm;
import org.springframework.security.oauth2.jwt.BadJwtException;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtValidationException;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;
import org.springframework.test.web.client.MockRestServiceServer;
import org.springframework.web.client.RestClient;

/**
 * Tests sin red del CU 1.1 y el RF-02: la verificación del JWT con las reglas
 * de {@link SupabaseJwtConfig} (tokens firmados con una clave RSA generada en
 * el test) y las llamadas de {@link SupabaseAuthIntegration} a Supabase Auth,
 * reemplazado por {@link MockRestServiceServer}.
 */
class SupabaseAuthIntegrationSinRedTest {

    private static final String BASE_URL = "https://proyecto-prueba.supabase.co";
    private static final String EMISOR = BASE_URL + "/auth/v1";
    private static final String SUB = "2b8e4c1a-9f3d-4a6b-8c7e-1d2f3a4b5c6d";
    private static final String SESSION_ID = "5f0c2d1e-7a3b-4c9d-8e1f-2a3b4c5d6e7f";

    private static RSAKey claveSupabase;
    private static RSAKey claveAjena;

    private NimbusJwtDecoder decoder;
    private MockRestServiceServer supabase;
    private SupabaseAuthIntegration integracion;

    @BeforeAll
    static void generarClaves() throws JOSEException {
        claveSupabase = new RSAKeyGenerator(2048).generate();
        claveAjena = new RSAKeyGenerator(2048).generate();
    }

    @BeforeEach
    void crearIntegracion() throws JOSEException {
        decoder = NimbusJwtDecoder.withPublicKey(claveSupabase.toRSAPublicKey())
                .signatureAlgorithm(SignatureAlgorithm.RS256)
                .build();
        decoder.setJwtValidator(SupabaseJwtConfig.validadorSupabase(BASE_URL));

        RestClient.Builder builder = RestClient.builder();
        supabase = MockRestServiceServer.bindTo(builder).build();
        integracion = new SupabaseAuthIntegration(builder, BASE_URL, "anon-key", "");
    }

    // --- verificación del JWT (decoder de SupabaseJwtConfig) ---------------

    @Test
    void tokenFirmadoPorSupabaseDevuelveElSubYElCorreo() throws JOSEException {
        String token = firmar(claveSupabase, EMISOR, SupabaseJwtConfig.AUDIENCIA, Instant.now().plus(1, ChronoUnit.HOURS));

        Jwt jwt = decoder.decode(token);

        assertThat(jwt.getSubject()).isEqualTo(SUB);
        assertThat(jwt.getClaimAsString("email")).isEqualTo("ana@example.uy");
        assertThat(jwt.getClaimAsString("session_id")).isEqualTo(SESSION_ID);
        assertThat(jwt.getTokenValue()).isEqualTo(token);
    }

    @Test
    void tokenVencidoSeRechazaPorVencimiento() throws JOSEException {
        String token = firmar(claveSupabase, EMISOR, SupabaseJwtConfig.AUDIENCIA, Instant.now().minus(10, ChronoUnit.MINUTES));

        JwtValidationException error = assertThrows(JwtValidationException.class, () -> decoder.decode(token));
        assertThat(error.getMessage()).contains("expired");
    }

    @Test
    void tokenFirmadoConOtraClaveSeRechaza() throws JOSEException {
        String token = firmar(claveAjena, EMISOR, SupabaseJwtConfig.AUDIENCIA, Instant.now().plus(1, ChronoUnit.HOURS));

        assertThrows(BadJwtException.class, () -> decoder.decode(token));
    }

    @Test
    void tokenDeOtroProyectoSeRechaza() throws JOSEException {
        String token = firmar(claveSupabase, "https://otro.supabase.co/auth/v1", SupabaseJwtConfig.AUDIENCIA,
                Instant.now().plus(1, ChronoUnit.HOURS));

        assertThrows(BadJwtException.class, () -> decoder.decode(token));
    }

    @Test
    void tokenSinAudienciaDeUsuarioAutenticadoSeRechaza() throws JOSEException {
        String token = firmar(claveSupabase, EMISOR, "anon", Instant.now().plus(1, ChronoUnit.HOURS));

        assertThrows(BadJwtException.class, () -> decoder.decode(token));
    }

    @Test
    void textoQueNoEsJwtSeRechaza() {
        assertThrows(BadJwtException.class, () -> decoder.decode("no-es-un-jwt"));
    }

    // --- iniciarSesion ------------------------------------------------------

    @Test
    void credencialesCorrectasDevuelvenLosTokensYElIdDeLaCuenta() {
        supabase.expect(requestTo(EMISOR + "/token?grant_type=password"))
                .andExpect(method(HttpMethod.POST))
                .andExpect(header("apikey", "anon-key"))
                .andRespond(withSuccess("""
                        {"access_token":"access-jwt","refresh_token":"refresh-token","token_type":"bearer",
                         "user":{"id":"%s","email":"ana@example.uy"}}
                        """.formatted(SUB), MediaType.APPLICATION_JSON));

        SesionDTO sesion = integracion.iniciarSesion("ana@example.uy", "Clave-2026");

        assertThat(sesion.accessToken()).isEqualTo("access-jwt");
        assertThat(sesion.refreshToken()).isEqualTo("refresh-token");
        assertThat(sesion.usuarioId()).isEqualTo(SUB);
        assertThat(sesion.email()).isEqualTo("ana@example.uy");
        supabase.verify();
    }

    @Test
    void credencialesIncorrectasLanzanCredencialesInvalidas() {
        supabase.expect(requestTo(EMISOR + "/token?grant_type=password"))
                .andRespond(withBadRequest().contentType(MediaType.APPLICATION_JSON).body("""
                        {"code":400,"error_code":"invalid_credentials","msg":"Invalid login credentials"}
                        """));

        assertThrows(CredencialesInvalidasException.class,
                () -> integracion.iniciarSesion("ana@example.uy", "incorrecta"));
    }

    @Test
    void correoSinConfirmarLanzaCuentaNoActivada() {
        supabase.expect(requestTo(EMISOR + "/token?grant_type=password"))
                .andRespond(withBadRequest().contentType(MediaType.APPLICATION_JSON).body("""
                        {"code":400,"error_code":"email_not_confirmed","msg":"Email not confirmed"}
                        """));

        assertThrows(CuentaNoActivadaException.class,
                () -> integracion.iniciarSesion("ana@example.uy", "Clave-2026"));
    }

    @Test
    void formatoDeErrorAnteriorDeSupabaseTambienSeReconoce() {
        supabase.expect(requestTo(EMISOR + "/token?grant_type=password"))
                .andRespond(withBadRequest().contentType(MediaType.APPLICATION_JSON).body("""
                        {"error":"invalid_grant","error_description":"Email not confirmed"}
                        """));

        assertThrows(CuentaNoActivadaException.class,
                () -> integracion.iniciarSesion("ana@example.uy", "Clave-2026"));
    }

    @Test
    void errorInternoDeSupabaseLanzaFallaDelServicio() {
        supabase.expect(requestTo(EMISOR + "/token?grant_type=password")).andRespond(withServerError());

        assertThrows(FallaServicioAuthException.class,
                () -> integracion.iniciarSesion("ana@example.uy", "Clave-2026"));
    }

    @Test
    void sinConfiguracionDeSupabaseLanzaFallaDelServicio() {
        SupabaseAuthIntegration sinConfigurar = new SupabaseAuthIntegration(RestClient.builder(), "", "", "");

        assertThrows(FallaServicioAuthException.class,
                () -> sinConfigurar.iniciarSesion("ana@example.uy", "Clave-2026"));
    }

    // --- cerrarSesion (RF-02) ------------------------------------------------

    @Test
    void cerrarSesionRevocaLaSesionDelTokenEnSupabase() {
        supabase.expect(requestTo(EMISOR + "/logout?scope=local"))
                .andExpect(method(HttpMethod.POST))
                .andExpect(header("apikey", "anon-key"))
                .andExpect(header("Authorization", "Bearer access-jwt"))
                .andRespond(withNoContent());

        integracion.cerrarSesion("access-jwt");

        supabase.verify();
    }

    @Test
    void cerrarUnaSesionYaCerradaNoEsError() {
        supabase.expect(requestTo(EMISOR + "/logout?scope=local")).andRespond(withStatus(HttpStatus.UNAUTHORIZED));

        integracion.cerrarSesion("access-jwt");

        supabase.verify();
    }

    @Test
    void errorInternoAlCerrarSesionLanzaFallaDelServicio() {
        supabase.expect(requestTo(EMISOR + "/logout?scope=local")).andRespond(withServerError());

        assertThrows(FallaServicioAuthException.class, () -> integracion.cerrarSesion("access-jwt"));
    }

    @Test
    void registrarCuentaConConfirmacionDeCorreoDevuelveElIdDeLaRaiz() {
        supabase.expect(requestTo(EMISOR + "/signup"))
                .andExpect(method(HttpMethod.POST))
                .andExpect(header("apikey", "anon-key"))
                .andRespond(withSuccess("""
                        {"id":"%s","email":"ana@example.uy","confirmation_sent_at":"2026-10-23T00:00:00Z"}
                        """.formatted(SUB), MediaType.APPLICATION_JSON));

        assertThat(integracion.registrarCuenta("ana@example.uy", "Clave-2026"))
                .hasToString(SUB);
        supabase.verify();
    }

    @Test
    void registrarCuentaSinConfirmacionDeCorreoDevuelveElIdDelUsuarioDeLaSesion() {
        supabase.expect(requestTo(EMISOR + "/signup"))
                .andRespond(withSuccess("""
                        {"access_token":"access-jwt","refresh_token":"refresh-token","token_type":"bearer",
                         "user":{"id":"%s","email":"ana@example.uy"}}
                        """.formatted(SUB), MediaType.APPLICATION_JSON));

        assertThat(integracion.registrarCuenta("ana@example.uy", "Clave-2026"))
                .hasToString(SUB);
    }

    @Test
    void registrarCuentaConCorreoExistenteEnSupabaseLanzaCuentaYaRegistrada() {
        supabase.expect(requestTo(EMISOR + "/signup"))
                .andRespond(withStatus(HttpStatus.UNPROCESSABLE_CONTENT)
                        .contentType(MediaType.APPLICATION_JSON)
                        .body("""
                                {"code":422,"error_code":"user_already_exists","msg":"User already registered"}
                                """));

        assertThrows(CuentaYaRegistradaException.class,
                () -> integracion.registrarCuenta("ana@example.uy", "Clave-2026"));
    }

    @Test
    void registrarCuentaNoAceptaElUsuarioOfuscadoDeUnCorreoDuplicado() {
        supabase.expect(requestTo(EMISOR + "/signup"))
                .andRespond(withSuccess("""
                        {"id":"%s","email":"ana@example.uy","identities":[]}
                        """.formatted(SUB), MediaType.APPLICATION_JSON));
        assertThrows(CuentaYaRegistradaException.class,
                () -> integracion.registrarCuenta("ana@example.uy", "Clave-2026"));
        supabase.verify();
    }

    @Test
    void registrarCuentaNoAceptaUnaIdentidadVaciaEnLaSesion() {
        supabase.expect(requestTo(EMISOR + "/signup"))
                .andRespond(withSuccess("""
                        {"user":{"id":"%s","email":"ana@example.uy","identities":[]}}
                        """.formatted(SUB), MediaType.APPLICATION_JSON));
        assertThrows(CuentaYaRegistradaException.class,
                () -> integracion.registrarCuenta("ana@example.uy", "Clave-2026"));
        supabase.verify();
    }

    @Test
    void registrarCuentaConContrasenaRechazadaLanzaFallaDelServicio() {
        supabase.expect(requestTo(EMISOR + "/signup"))
                .andRespond(withStatus(HttpStatus.UNPROCESSABLE_CONTENT)
                        .contentType(MediaType.APPLICATION_JSON)
                        .body("""
                                {"code":422,"error_code":"weak_password","msg":"Password should be at least 6 characters"}
                                """));

        assertThrows(FallaServicioAuthException.class,
                () -> integracion.registrarCuenta("ana@example.uy", "123"));
    }

    @Test
    void registrarCuentaSinIdEnLaRespuestaLanzaFallaDelServicio() {
        supabase.expect(requestTo(EMISOR + "/signup"))
                .andRespond(withSuccess("{}", MediaType.APPLICATION_JSON));

        assertThrows(FallaServicioAuthException.class,
                () -> integracion.registrarCuenta("ana@example.uy", "Clave-2026"));
    }

    private static String firmar(RSAKey clave, String emisor, String audiencia, Instant vencimiento)
            throws JOSEException {
        JWTClaimsSet claims = new JWTClaimsSet.Builder()
                .subject(SUB)
                .issuer(emisor)
                .audience(audiencia)
                .claim("email", "ana@example.uy")
                .claim("role", "authenticated")
                .claim("session_id", SESSION_ID)
                .issueTime(Date.from(vencimiento.minus(1, ChronoUnit.HOURS)))
                .expirationTime(Date.from(vencimiento))
                .build();
        SignedJWT jwt = new SignedJWT(new JWSHeader(JWSAlgorithm.RS256), claims);
        jwt.sign(new RSASSASigner(clave));
        return jwt.serialize();
    }
}
