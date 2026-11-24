package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.dto.PerfilDTO;
import com.grupo2_sem2_2026.medisync.dto.EditarPerfilRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.model.Genero;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import com.grupo2_sem2_2026.medisync.service.UsuarioService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.mockito.ArgumentCaptor;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.util.List;

import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.verify;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** RF-05 — GET /api/usuarios/perfil (perfil propio). */
@WebMvcTest(UsuarioController.class)
@Import(WebSecurityConfig.class)
class PerfilControllerTest {

    private static final SesionDTO PACIENTE =
            new SesionDTO("jwt", null, "42", "ana@example.uy", "Ana Pérez", Perfil.PACIENTE);

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private UsuarioService usuarioService;
    @MockitoBean
    private JwtDecoder supabaseJwtDecoder;
    @MockitoBean
    private AuthService authService;

    @Test
    void unPacienteObtieneSuPerfilAunqueGetUsuariosSeaSoloDeGestion() throws Exception {
        when(usuarioService.obtenerPerfil(PACIENTE)).thenReturn(
                new PerfilDTO("Ana", "Pérez", "ana@example.uy", "099123456", "Av. Brasil 123", Genero.FEMENINO, true, "12345678"));

        mockMvc.perform(get("/api/usuarios/perfil").with(authentication(sesion(PACIENTE, "PACIENTE"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.nombre").value("Ana"))
                .andExpect(jsonPath("$.email").value("ana@example.uy"))
                .andExpect(jsonPath("$.telefono").value("099123456"))
                .andExpect(jsonPath("$.genero").value("FEMENINO"))
                .andExpect(jsonPath("$.notificacionesEmail").value(true))
                .andExpect(jsonPath("$.cedula").value("12345678"));
    }

    @Test
    void editarPerfilRecibeFalseSinConfundirloConCampoAusente() throws Exception {
        when(usuarioService.editarPerfil(eq(PACIENTE), eq(42L), any())).thenReturn(
                new PerfilDTO("Ana", "Pérez", "ana@example.uy", null, null, null, false, "12345678"));

        mockMvc.perform(put("/api/usuarios/42")
                        .with(authentication(sesion(PACIENTE, "PACIENTE")))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"notificacionesEmail\":false}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.notificacionesEmail").value(false));

        ArgumentCaptor<EditarPerfilRequest> captor = ArgumentCaptor.forClass(EditarPerfilRequest.class);
        verify(usuarioService).editarPerfil(eq(PACIENTE), eq(42L), captor.capture());
        assertFalse(captor.getValue().notificacionesEmail());
    }

    @Test
    void unClienteAnteriorPuedeEditarSinEnviarLaPreferencia() throws Exception {
        when(usuarioService.editarPerfil(eq(PACIENTE), eq(42L), any())).thenReturn(
                new PerfilDTO("Ana", "Pérez", "ana@example.uy", "099", null, null, false, "12345678"));

        mockMvc.perform(put("/api/usuarios/42")
                        .with(authentication(sesion(PACIENTE, "PACIENTE")))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"telefono\":\"099\"}"))
                .andExpect(status().isOk());

        ArgumentCaptor<EditarPerfilRequest> captor = ArgumentCaptor.forClass(EditarPerfilRequest.class);
        verify(usuarioService).editarPerfil(eq(PACIENTE), eq(42L), captor.capture());
        assertNull(captor.getValue().notificacionesEmail());
    }

    @Test
    void sinTokenResponde401() throws Exception {
        mockMvc.perform(get("/api/usuarios/perfil")).andExpect(status().isUnauthorized());

        verifyNoInteractions(usuarioService);
    }

    private static Authentication sesion(SesionDTO sesion, String rol) {
        return UsernamePasswordAuthenticationToken.authenticated(
                sesion, null, List.of(new SimpleGrantedAuthority("ROLE_" + rol)));
    }
}
