package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import com.grupo2_sem2_2026.medisync.service.TokenFcmService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.dao.DataIntegrityViolationException;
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
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * Contrato HTTP del registro/baja del token FCM del dispositivo (RNF-10 ·
 * canal push): POST/DELETE /api/notificaciones/dispositivos, solo perfil
 * PACIENTE. El paciente sale de la sesión, nunca del body.
 */
@WebMvcTest(TokenFcmController.class)
@Import(WebSecurityConfig.class)
class TokenFcmControllerTest {

    private static final SesionDTO PACIENTE =
            new SesionDTO("jwt", null, "42", "ana@example.uy", "Ana Pérez", Perfil.PACIENTE);
    private static final SesionDTO MEDICO =
            new SesionDTO("jwt", null, "9", "marta@medisync.uy", "Marta Suárez", Perfil.MEDICO);
    private static final String BODY = """
            {"token":"dKj8x2Aa-token-del-dispositivo"}""";

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private TokenFcmService tokenFcmService;
    // dependencias de la cadena real de seguridad
    @MockitoBean
    private JwtDecoder supabaseJwtDecoder;
    @MockitoBean
    private AuthService authService;

    @Test
    void postConPerfilPacienteRegistraElTokenYResponde204() throws Exception {
        mockMvc.perform(post("/api/notificaciones/dispositivos").with(authentication(sesion(PACIENTE, "PACIENTE")))
                        .contentType(MediaType.APPLICATION_JSON).content(BODY))
                .andExpect(status().isNoContent());

        verify(tokenFcmService).registrar(eq(PACIENTE), eq("dKj8x2Aa-token-del-dispositivo"));
    }

    @Test
    void postRepetidoSigueSiendo204YElServiceDecideLaIdempotencia() throws Exception {
        mockMvc.perform(post("/api/notificaciones/dispositivos").with(authentication(sesion(PACIENTE, "PACIENTE")))
                        .contentType(MediaType.APPLICATION_JSON).content(BODY))
                .andExpect(status().isNoContent());
        mockMvc.perform(post("/api/notificaciones/dispositivos").with(authentication(sesion(PACIENTE, "PACIENTE")))
                        .contentType(MediaType.APPLICATION_JSON).content(BODY))
                .andExpect(status().isNoContent());

        verify(tokenFcmService, times(2)).registrar(any(), any());
    }

    @Test
    void postConTokenVacíoResponde400ProblemDetail() throws Exception {
        mockMvc.perform(post("/api/notificaciones/dispositivos").with(authentication(sesion(PACIENTE, "PACIENTE")))
                        .contentType(MediaType.APPLICATION_JSON).content("{\"token\":\"  \"}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.title").value("Solicitud inválida"))
                .andExpect(jsonPath("$.detail").value("El campo 'token': El token del dispositivo es obligatorio."))
                .andExpect(jsonPath("$.campo").value("token"));

        verifyNoInteractions(tokenFcmService);
    }

    @Test
    void unaCarreraDeConcurrenciaSeReintentaUnaVezYSigueRespondiendo204() throws Exception {
        // dos registros concurrentes del mismo token nuevo: el segundo insert choca con el
        // unique de V7; el controller reintenta una vez y el alta cae en no-op o reasignación
        doThrow(new DataIntegrityViolationException("duplicate key value violates unique constraint"))
                .doNothing()
                .when(tokenFcmService).registrar(any(), any());

        mockMvc.perform(post("/api/notificaciones/dispositivos").with(authentication(sesion(PACIENTE, "PACIENTE")))
                        .contentType(MediaType.APPLICATION_JSON).content(BODY))
                .andExpect(status().isNoContent());

        verify(tokenFcmService, times(2)).registrar(eq(PACIENTE), eq("dKj8x2Aa-token-del-dispositivo"));
    }

    @Test
    void deleteConTokenVacíoTambiénResponde400ProblemDetail() throws Exception {
        mockMvc.perform(delete("/api/notificaciones/dispositivos").with(authentication(sesion(PACIENTE, "PACIENTE")))
                        .contentType(MediaType.APPLICATION_JSON).content("{\"token\":\"  \"}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.title").value("Solicitud inválida"))
                .andExpect(jsonPath("$.detail").value("El campo 'token': El token del dispositivo es obligatorio."));

        verifyNoInteractions(tokenFcmService);
    }

    @Test
    void deleteResponde204AunqueElServiceNoBorreNada() throws Exception {
        // la baja es best-effort: token inexistente o ajeno termina sin error y siempre 204
        mockMvc.perform(delete("/api/notificaciones/dispositivos").with(authentication(sesion(PACIENTE, "PACIENTE")))
                        .contentType(MediaType.APPLICATION_JSON).content(BODY))
                .andExpect(status().isNoContent());

        verify(tokenFcmService).eliminar(eq(PACIENTE), eq("dKj8x2Aa-token-del-dispositivo"));
    }

    @Test
    void sinTokenResponde401YOtroPerfilResponde403() throws Exception {
        mockMvc.perform(post("/api/notificaciones/dispositivos")
                        .contentType(MediaType.APPLICATION_JSON).content(BODY))
                .andExpect(status().isUnauthorized());
        mockMvc.perform(post("/api/notificaciones/dispositivos").with(authentication(sesion(MEDICO, "MEDICO")))
                        .contentType(MediaType.APPLICATION_JSON).content(BODY))
                .andExpect(status().isForbidden());
        mockMvc.perform(delete("/api/notificaciones/dispositivos").with(authentication(sesion(MEDICO, "MEDICO")))
                        .contentType(MediaType.APPLICATION_JSON).content(BODY))
                .andExpect(status().isForbidden());

        verifyNoInteractions(tokenFcmService);
    }

    private static Authentication sesion(SesionDTO sesion, String rol) {
        return UsernamePasswordAuthenticationToken.authenticated(
                sesion, null, List.of(new SimpleGrantedAuthority("ROLE_" + rol)));
    }
}
