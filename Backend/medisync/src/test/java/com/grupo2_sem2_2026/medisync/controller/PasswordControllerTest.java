package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.dto.CambioPasswordRequest;
import com.grupo2_sem2_2026.medisync.dto.ResetPasswordRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.PasswordActualIncorrectaException;
import com.grupo2_sem2_2026.medisync.exception.TokenInvalidoException;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import com.grupo2_sem2_2026.medisync.service.DosPasosService;
import com.grupo2_sem2_2026.medisync.service.UsoCanalService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.verify;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** RF-03 y RF-04 — endpoints de contraseña de /api/auth. */
@WebMvcTest(AutentificacionController.class)
@Import(WebSecurityConfig.class)
class PasswordControllerTest {

    private static final SesionDTO PACIENTE =
            new SesionDTO("jwt", null, "42", "ana@example.uy", "Ana Pérez", Perfil.PACIENTE);

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private AuthService authService;
    @MockitoBean
    private DosPasosService dosPasosService;
    @MockitoBean
    private UsoCanalService usoCanalService;
    @MockitoBean
    private JwtDecoder supabaseJwtDecoder;

    @Test
    void cambiarPasswordAutenticadoResponde204YPasaLaSesion() throws Exception {
        mockMvc.perform(post("/api/auth/cambiar-password")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"passwordActual\":\"vieja-123\",\"passwordNueva\":\"nueva-456\"}")
                        .with(authentication(sesion(PACIENTE, "PACIENTE"))))
                .andExpect(status().isNoContent());

        verify(authService).cambiarPassword(eq(PACIENTE), eq(new CambioPasswordRequest("vieja-123", "nueva-456")));
    }

    @Test
    void cambiarPasswordConLaActualIncorrectaResponde400YSinTokenResponde401() throws Exception {
        doThrow(new PasswordActualIncorrectaException("La contraseña actual es incorrecta."))
                .when(authService).cambiarPassword(any(), any());

        mockMvc.perform(post("/api/auth/cambiar-password")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"passwordActual\":\"mal\",\"passwordNueva\":\"nueva-456\"}")
                        .with(authentication(sesion(PACIENTE, "PACIENTE"))))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.detail").value("La contraseña actual es incorrecta."));

        mockMvc.perform(post("/api/auth/cambiar-password")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"passwordActual\":\"a\",\"passwordNueva\":\"b\"}"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void recuperarPasswordEsPublicoYResponde204() throws Exception {
        mockMvc.perform(post("/api/auth/recuperar-password")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"email\":\"ana@example.uy\"}"))
                .andExpect(status().isNoContent());

        verify(authService).solicitarRecuperacionPassword("ana@example.uy");
    }

    @Test
    void restablecerPasswordEsPublicoYUnEnlaceInvalidoResponde400() throws Exception {
        mockMvc.perform(post("/api/auth/restablecer-password")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"tokenRecuperacion\":\"hash\",\"passwordNueva\":\"nueva-456\"}"))
                .andExpect(status().isNoContent());
        verify(authService).restablecerPassword(new ResetPasswordRequest("hash", "nueva-456"));

        doThrow(new TokenInvalidoException("El enlace de recuperación es inválido."))
                .when(authService).restablecerPassword(any());
        mockMvc.perform(post("/api/auth/restablecer-password")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"tokenRecuperacion\":\"usado\",\"passwordNueva\":\"nueva-456\"}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.detail").value("El enlace de recuperación es inválido."));
    }

    private static Authentication sesion(SesionDTO sesion, String rol) {
        return UsernamePasswordAuthenticationToken.authenticated(
                sesion, null, List.of(new SimpleGrantedAuthority("ROLE_" + rol)));
    }
}
