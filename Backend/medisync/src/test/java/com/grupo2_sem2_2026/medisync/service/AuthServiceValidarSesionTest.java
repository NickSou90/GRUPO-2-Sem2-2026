package com.grupo2_sem2_2026.medisync.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.mock;

import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.TokenExpiradoException;
import com.grupo2_sem2_2026.medisync.exception.TokenInvalidoException;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.repository.UsuarioRepository;
import java.nio.charset.StandardCharsets;
import java.util.Base64;
import org.junit.jupiter.api.Test;

/**
 * Tests unitarios del STUB {@link AuthService#validarSesion(String)} (día 0):
 * decodifica payloads fabricados SIN verificación de firma (la firma llega en
 * el sprint 2, CU 1.1, contra el JWKS de Supabase). Sin Spring ni BD — solo la
 * lógica del stub (la regla de seguridad se prueba en
 * {@code config/SecurityConfigTest}).
 */
class AuthServiceValidarSesionTest {

    // validarSesion no usa el repositorio; alcanza con un mock vacío
    private final AuthService authService = new AuthService(mock(UsuarioRepository.class));

    @Test
    void tokenNuloEsInvalido() {
        TokenInvalidoException error = assertThrows(TokenInvalidoException.class,
            () -> authService.validarSesion(null));
        assertThat(error.getMessage()).isEqualTo("Formato de token inválido: se requiere 'Bearer <token>'.");
    }

    @Test
    void headerNoBearerEsInvalido() {
        TokenInvalidoException error = assertThrows(TokenInvalidoException.class,
            () -> authService.validarSesion("Basic dXN1YXJpbw=="));
        assertThat(error.getMessage()).isEqualTo("Formato de token inválido: se requiere 'Bearer <token>'.");
    }

    @Test
    void bearerConTokenVacioEsInvalido() {
        assertThrows(TokenInvalidoException.class, () -> authService.validarSesion("Bearer "));
    }

    @Test
    void jwtDeTresPartesDecodificaPerfilYPersona() {
        String token = bearerJwt(expiracionFutura(3600), "ADMINISTRADOR");
        SesionDTO sesion = authService.validarSesion(token);
        assertThat(sesion.usuarioId()).isEqualTo("user-1");
        assertThat(sesion.email()).isEqualTo("admin@medisync.com");
        assertThat(sesion.nombreCompleto()).isEqualTo("Admin Prueba");
        assertThat(sesion.perfil()).isEqualTo(Perfil.ADMINISTRADOR);
        // accessToken: el token crudo, sin el prefijo "Bearer " del header
        assertThat(sesion.accessToken()).isEqualTo(token.substring("Bearer ".length()));
        assertThat(sesion.refreshToken()).isNull();
    }

    @Test
    void payloadBase64UnicoTambienSeDecodificaEntero() {
        String token = "Bearer " + base64url(payload(expiracionFutura(60), "MEDICO"));
        SesionDTO sesion = authService.validarSesion(token);
        assertThat(sesion.perfil()).isEqualTo(Perfil.MEDICO);
        assertThat(sesion.usuarioId()).isEqualTo("user-1");
    }

    @Test
    void sinClaimDePerfilUsaElDefaultFuncionario() {
        String payloadSinPerfil = "{\"exp\": " + expiracionFutura(60) + ", \"sub\": \"user-1\"}";
        String token = bearerJwt(payloadSinPerfil);
        assertThat(authService.validarSesion(token).perfil()).isEqualTo(Perfil.FUNCIONARIO);
    }

    @Test
    void expVencidaDaTokenExpirado() {
        String token = bearerJwt(expiracionFutura(-60), "PACIENTE");
        TokenExpiradoException error = assertThrows(TokenExpiradoException.class,
            () -> authService.validarSesion(token));
        assertThat(error.getMessage()).isEqualTo("El token de sesión está vencido.");
    }

    @Test
    void sinClaimExpSeTrataComoVencido() {
        String token = bearerJwt("{\"sub\": \"user-1\", \"perfil\": \"PACIENTE\"}");
        TokenExpiradoException error = assertThrows(TokenExpiradoException.class,
            () -> authService.validarSesion(token));
        assertThat(error.getMessage()).isEqualTo("El token de sesión está vencido.");
    }

    @Test
    void perfilFueraDelEnumEsInvalido() {
        String token = bearerJwt(expiracionFutura(60), "MECANICO");
        TokenInvalidoException error = assertThrows(TokenInvalidoException.class,
            () -> authService.validarSesion(token));
        assertThat(error.getMessage()).isEqualTo("El perfil indicado en el token no es válido.");
    }

    @Test
    void base64IlegibleEsInvalido() {
        assertThrows(TokenInvalidoException.class, () -> authService.validarSesion("Bearer %%%"));
    }

    @Test
    void tokenDeDosPartesEsInvalido() {
        assertThrows(TokenInvalidoException.class,
            () -> authService.validarSesion("Bearer " + base64url("a") + "." + base64url("b")));
    }

    @Test
    void jsonIlegibleEsInvalido() {
        assertThrows(TokenInvalidoException.class,
            () -> authService.validarSesion("Bearer " + base64url("{\"sin cerrar")));
    }

    @Test
    void jsonQueNoEsObjetoEsInvalido() {
        assertThrows(TokenInvalidoException.class,
            () -> authService.validarSesion("Bearer " + base64url("1234")));
    }

    private static String expiracionFutura(long segundos) {
        return String.valueOf(System.currentTimeMillis() / 1000L + segundos);
    }

    private static String bearerJwt(String payloadJson) {
        return "Bearer " + base64url("{\"alg\": \"none\", \"typ\": \"JWT\"}")
            + "." + base64url(payloadJson)
            + "." + base64url("firma-falsa-del-stub");
    }

    private static String bearerJwt(String exp, String perfil) {
        return bearerJwt(payload(exp, perfil));
    }

    private static String payload(String exp, String perfil) {
        return "{\"exp\": " + exp + ", \"sub\": \"user-1\", \"email\": \"admin@medisync.com\","
            + " \"name\": \"Admin Prueba\", \"" + AuthService.CLAIM_PERFIL + "\": \"" + perfil + "\"}";
    }

    private static String base64url(String contenido) {
        return Base64.getUrlEncoder().withoutPadding()
            .encodeToString(contenido.getBytes(StandardCharsets.UTF_8));
    }
}
