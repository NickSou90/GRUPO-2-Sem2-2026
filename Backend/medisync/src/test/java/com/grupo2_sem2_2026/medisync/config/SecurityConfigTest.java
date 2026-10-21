package com.grupo2_sem2_2026.medisync.config;

import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.BDDMockito.given;
import static org.springframework.security.test.web.servlet.response.SecurityMockMvcResultMatchers.authenticated;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.TokenExpiradoException;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import java.nio.charset.StandardCharsets;
import java.util.Base64;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

/**
 * Tests de la cadena de seguridad del día 0 (WebSecurityConfig + JwtAuthFilter)
 * — sin BD y en segundos (patrón POC §4.9.4: @WebMvcTest + MockMvc).
 *
 * <p>El {@link AuthService} es un MOCK: aquí se prueba la REGLA (config +
 * filtro), no el stub — el stub real se prueba en
 * {@code AuthServiceValidarSesionTest}. Los tokens son payloads fabricados
 * (sin firma): el requisito de firma llega en el sprint 2 (CU 1.1) con un
 * token real de Supabase (deuda, P4).</p>
 */
@WebMvcTest(controllers = RutaProtegidaController.class)
@Import(WebSecurityConfig.class)
class SecurityConfigTest {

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
    void altaDeEspecialidadSinTokenDa401ProblemDetail() throws Exception {
        mockMvc.perform(post("/api/especialidades"))
            .andExpect(status().is(401))
            .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON))
            .andExpect(jsonPath("$.title").value("No autorizado"))
            .andExpect(jsonPath("$.detail").value("Se requiere un token Bearer válido."));
    }

    @Test
    void altaDeEspecialidadConTokenAdminPasaAlControllerAutenticado() throws Exception {
        given(authService.validarSesion(anyString())).willReturn(
            new SesionDTO("Bearer fabricado", null, "user-1", "admin@medisync.com",
                "Admin Prueba", Perfil.ADMINISTRADOR));
        mockMvc.perform(post("/api/especialidades")
                .header("Authorization", bearerFabricado(Perfil.ADMINISTRADOR)))
            .andExpect(status().isOk())
            .andExpect(authenticated())
            .andExpect(jsonPath("$.ok").value(true));
    }

    @Test
    void altaDeEspecialidadConRolInsuficienteDa403ProblemDetail() throws Exception {
        given(authService.validarSesion(anyString())).willReturn(
            new SesionDTO("Bearer fabricado", null, "user-medico", "medico@medisync.com",
                "Médica Prueba", Perfil.MEDICO));
        mockMvc.perform(post("/api/especialidades")
                .header("Authorization", bearerFabricado(Perfil.MEDICO)))
            .andExpect(status().is(403))
            .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON))
            .andExpect(jsonPath("$.type").value("https://medisync.com/errors/acceso-prohibido"))
            .andExpect(jsonPath("$.title").value("Acceso prohibido"))
            .andExpect(jsonPath("$.detail").value("El rol del token no permite esta operación."));
    }

    @Test
    void usuariosConTokenExpiradoDa401ProblemDetailConDetalleExacto() throws Exception {
        given(authService.validarSesion(anyString()))
            .willThrow(new TokenExpiradoException("El token de sesión está vencido."));
        mockMvc.perform(get("/api/usuarios")
                .header("Authorization", bearerFabricado(Perfil.ADMINISTRADOR)))
            .andExpect(status().is(401))
            .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON))
            .andExpect(jsonPath("$.detail").value("El token de sesión está vencido."));
    }

    /**
     * Bearer fabricado (STUB sprint 1): JWT de 3 partes con header/signature
     * falsos y payload con {@code exp} futuro y claim de perfil — documenta el
     * formato que el stub espera; el contenido NO se valida aquí (AuthService
     * es mock).
     */
    private static String bearerFabricado(Perfil perfil) {
        String expFuturo = String.valueOf(System.currentTimeMillis() / 1000L + 3600);
        String payload = "{\"exp\": " + expFuturo + ", \"sub\": \"user-1\", \"email\": \"admin@medisync.com\","
            + " \"name\": \"Admin Prueba\", \"" + AuthService.CLAIM_PERFIL + "\": \"" + perfil.name() + "\"}";
        return "Bearer " + base64url("{\"alg\": \"none\", \"typ\": \"JWT\"}")
            + "." + base64url(payload)
            + "." + base64url("firma-falsa-del-stub");
    }

    private static String base64url(String contenido) {
        return Base64.getUrlEncoder().withoutPadding()
            .encodeToString(contenido.getBytes(StandardCharsets.UTF_8));
    }
}
