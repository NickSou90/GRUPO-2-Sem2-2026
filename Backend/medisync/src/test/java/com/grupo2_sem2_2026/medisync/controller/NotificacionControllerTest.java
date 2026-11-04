package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.dto.NotificacionDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import com.grupo2_sem2_2026.medisync.service.NotificacionService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.time.OffsetDateTime;
import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** RF-35 — GET /api/notificaciones. */
@WebMvcTest(NotificacionController.class)
@Import(WebSecurityConfig.class)
class NotificacionControllerTest {

    private static final SesionDTO PACIENTE =
            new SesionDTO("jwt", null, "42", "ana@example.uy", "Ana Pérez", Perfil.PACIENTE);
    private static final SesionDTO MEDICO =
            new SesionDTO("jwt", null, "9", "marta@medisync.uy", "Marta Suárez", Perfil.MEDICO);

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private NotificacionService notificacionService;
    @MockitoBean
    private JwtDecoder supabaseJwtDecoder;
    @MockitoBean
    private AuthService authService;

    @Test
    void devuelveLasNotificacionesDelPacienteConElFormatoDelProyecto() throws Exception {
        when(notificacionService.listarNotificaciones(eq(PACIENTE), any())).thenReturn(new PageImpl<>(
                List.of(new NotificacionDTO(3L, "Le recordamos su consulta", OffsetDateTime.parse("2026-11-02T10:00:00-03:00"))),
                PageRequest.of(0, 20), 1));

        mockMvc.perform(get("/api/notificaciones").with(authentication(sesion(PACIENTE, "PACIENTE"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.contenido[0].id").value(3))
                .andExpect(jsonPath("$.contenido[0].mensaje").value("Le recordamos su consulta"))
                .andExpect(jsonPath("$.totalElementos").value(1));
    }

    @Test
    void paginacionInvalidaResponde400() throws Exception {
        mockMvc.perform(get("/api/notificaciones").param("tamano", "0")
                        .with(authentication(sesion(PACIENTE, "PACIENTE"))))
                .andExpect(status().isBadRequest());

        verifyNoInteractions(notificacionService);
    }

    @Test
    void sinTokenResponde401YOtroPerfilResponde403() throws Exception {
        mockMvc.perform(get("/api/notificaciones")).andExpect(status().isUnauthorized());
        mockMvc.perform(get("/api/notificaciones").with(authentication(sesion(MEDICO, "MEDICO"))))
                .andExpect(status().isForbidden());

        verifyNoInteractions(notificacionService);
    }

    private static Authentication sesion(SesionDTO sesion, String rol) {
        return UsernamePasswordAuthenticationToken.authenticated(
                sesion, null, List.of(new SimpleGrantedAuthority("ROLE_" + rol)));
    }
}
