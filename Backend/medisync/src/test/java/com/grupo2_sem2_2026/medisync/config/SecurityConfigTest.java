package com.grupo2_sem2_2026.medisync.config;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.springframework.security.test.web.servlet.response.SecurityMockMvcResultMatchers.authenticated;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.TokenInvalidoException;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import java.time.Instant;
import java.util.List;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.security.oauth2.core.OAuth2Error;
import org.springframework.security.oauth2.jwt.BadJwtException;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtValidationException;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

/**
 * Tests de la cadena de seguridad (WebSecurityConfig + resource server de
 * Spring + SesionJwtAuthenticationConverter) — sin BD y en segundos (patrón
 * POC §4.9.4: @WebMvcTest + MockMvc).
 *
 * <p>El {@link JwtDecoder} y el {@link AuthService} son mocks: acá se prueba
 * la REGLA de la cadena (rutas, roles, formato de los 401/403). La
 * verificación criptográfica del JWT se prueba con tokens firmados en
 * {@code SupabaseAuthIntegrationSinRedTest} y las reglas de sesión en
 * {@code AuthServiceValidarSesionTest}.</p>
 */
@WebMvcTest(controllers = RutaProtegidaController.class)
@Import({WebSecurityConfig.class, RutaProtegidaController.class})
class SecurityConfigTest {

    private static final String TOKEN = "jwt-de-prueba";

    @MockitoBean
    private JwtDecoder supabaseJwtDecoder;

    @MockitoBean
    private AuthService authService;

    @Autowired
    private MockMvc mockMvc;

    @Test
    void registroDePacienteSinTokenEsPublicoYLlegaAlController() throws Exception {
        mockMvc.perform(post("/api/pacientes/registro"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.ok").value(true));
    }

    @Test
    void rutaPublicaIgnoraUnTokenVencidoGuardadoEnElCliente() throws Exception {
        mockMvc.perform(post("/api/pacientes/registro").header("Authorization", "Bearer " + TOKEN))
            .andExpect(status().isOk());
        verify(supabaseJwtDecoder, never()).decode(anyString());
    }

    @Test
    void altaDeEspecialidadSinTokenDa401ProblemDetail() throws Exception {
        mockMvc.perform(post("/api/especialidades"))
            .andExpect(status().is(401))
            .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON))
            .andExpect(header().string("WWW-Authenticate", "Bearer"))
            .andExpect(jsonPath("$.type").value("https://medisync.com/errors/acceso-no-autorizado"))
            .andExpect(jsonPath("$.title").value("No autorizado"))
            .andExpect(jsonPath("$.detail").value("Se requiere un token Bearer válido."));
    }

    @Test
    void headerQueNoEsBearerSeTrataComoSinToken() throws Exception {
        mockMvc.perform(post("/api/especialidades").header("Authorization", "Basic dXN1YXJpbw=="))
            .andExpect(status().is(401))
            .andExpect(jsonPath("$.type").value("https://medisync.com/errors/acceso-no-autorizado"));
    }

    @Test
    void altaDeEspecialidadConTokenAdminPasaAlControllerAutenticado() throws Exception {
        tokenValidoDe(Perfil.ADMINISTRADOR);

        mockMvc.perform(post("/api/especialidades").header("Authorization", "Bearer " + TOKEN))
            .andExpect(status().isOk())
            .andExpect(authenticated().withRoles("ADMINISTRADOR"))
            .andExpect(jsonPath("$.ok").value(true));
    }

    @Test
    void altaDeEspecialidadConRolInsuficienteDa403ProblemDetail() throws Exception {
        tokenValidoDe(Perfil.MEDICO);

        mockMvc.perform(post("/api/especialidades").header("Authorization", "Bearer " + TOKEN))
            .andExpect(status().is(403))
            .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON))
            .andExpect(jsonPath("$.type").value("https://medisync.com/errors/acceso-prohibido"))
            .andExpect(jsonPath("$.title").value("Acceso prohibido"))
            .andExpect(jsonPath("$.detail").value("El rol del token no permite esta operación."));
    }

    @Test
    void altaDePacienteConTokenAdminPasaAlController() throws Exception {
        tokenValidoDe(Perfil.ADMINISTRADOR);

        mockMvc.perform(post("/api/pacientes").header("Authorization", "Bearer " + TOKEN))
            .andExpect(status().isOk())
            .andExpect(authenticated().withRoles("ADMINISTRADOR"));
    }

    @Test
    void altaDePacienteConTokenFuncionarioDa403() throws Exception {
        // CU 3.2: el unico actor es el administrador
        tokenValidoDe(Perfil.FUNCIONARIO);

        mockMvc.perform(post("/api/pacientes").header("Authorization", "Bearer " + TOKEN))
            .andExpect(status().is(403))
            .andExpect(jsonPath("$.type").value("https://medisync.com/errors/acceso-prohibido"));
    }

    @Test
    void usuariosConTokenExpiradoDa401ProblemDetailConDetalleExacto() throws Exception {
        String vencido = "Jwt expired at 2026-10-21T10:00:00Z";
        given(supabaseJwtDecoder.decode(TOKEN)).willThrow(
            new JwtValidationException(vencido, List.of(new OAuth2Error("invalid_token", vencido, null))));

        mockMvc.perform(get("/api/usuarios").header("Authorization", "Bearer " + TOKEN))
            .andExpect(status().is(401))
            .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON))
            .andExpect(header().string("WWW-Authenticate", "Bearer error=\"invalid_token\""))
            .andExpect(jsonPath("$.type").value("https://medisync.com/errors/token-expirado"))
            .andExpect(jsonPath("$.detail").value("El token de sesión está vencido."));
    }

    @Test
    void tokenConFirmaInvalidaDa401TokenInvalido() throws Exception {
        given(supabaseJwtDecoder.decode(TOKEN)).willThrow(new BadJwtException("Signed JWT rejected: Invalid signature"));

        mockMvc.perform(post("/api/especialidades").header("Authorization", "Bearer " + TOKEN))
            .andExpect(status().is(401))
            .andExpect(jsonPath("$.type").value("https://medisync.com/errors/token-invalido"))
            .andExpect(jsonPath("$.detail").value("El token de sesión no es válido."));
        verify(authService, never()).sesionAutenticada(any());
    }

    @Test
    void tokenDeUnaSesionCerradaDa401ConElDetalleDeLaSesion() throws Exception {
        Jwt jwt = jwt();
        given(supabaseJwtDecoder.decode(TOKEN)).willReturn(jwt);
        given(authService.sesionAutenticada(jwt))
            .willThrow(new TokenInvalidoException("La sesión fue cerrada o ya no es válida."));

        mockMvc.perform(post("/api/especialidades").header("Authorization", "Bearer " + TOKEN))
            .andExpect(status().is(401))
            .andExpect(jsonPath("$.type").value("https://medisync.com/errors/token-invalido"))
            .andExpect(jsonPath("$.detail").value("La sesión fue cerrada o ya no es válida."));
    }

    private void tokenValidoDe(Perfil perfil) {
        Jwt jwt = jwt();
        given(supabaseJwtDecoder.decode(TOKEN)).willReturn(jwt);
        given(authService.sesionAutenticada(jwt)).willReturn(
            new SesionDTO(TOKEN, null, "1", "usuario@medisync.uy", "Usuario Prueba", perfil));
    }

    private static Jwt jwt() {
        return Jwt.withTokenValue(TOKEN)
            .header("alg", "RS256")
            .subject("2b8e4c1a-9f3d-4a6b-8c7e-1d2f3a4b5c6d")
            .claim("session_id", "5f0c2d1e-7a3b-4c9d-8e1f-2a3b4c5d6e7f")
            .issuedAt(Instant.now())
            .expiresAt(Instant.now().plusSeconds(3600))
            .build();
    }
}
