package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import com.grupo2_sem2_2026.medisync.service.ReservaService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.util.List;

import static org.mockito.Mockito.verifyNoInteractions;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** La regla de seguridad de la emisión debe coincidir con la ruta real del controller. */
@WebMvcTest(ReservaController.class)
@Import(WebSecurityConfig.class)
class ReservaRutasSeguridadTest {

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private ReservaService reservaService;
    @MockitoBean
    private JwtDecoder supabaseJwtDecoder;
    @MockitoBean
    private AuthService authService;

    @Test
    void unPacienteNoPuedeEmitirOrdenesEnLaRutaReal() throws Exception {
        SesionDTO paciente = new SesionDTO("jwt", null, "42", "ana@example.uy", "Ana", Perfil.PACIENTE);
        Authentication autenticacion = UsernamePasswordAuthenticationToken.authenticated(
                paciente, null, List.of(new SimpleGrantedAuthority("ROLE_PACIENTE")));

        mockMvc.perform(post("/api/reservas/73/emitir").with(authentication(autenticacion)))
                .andExpect(status().isForbidden());

        verifyNoInteractions(reservaService);
    }

    @Test
    void unPacienteNoPuedeBuscarReservasPendientesDeEmision() throws Exception {
        SesionDTO paciente = new SesionDTO("jwt", null, "42", "ana@example.uy", "Ana", Perfil.PACIENTE);
        Authentication autenticacion = UsernamePasswordAuthenticationToken.authenticated(
                paciente, null, List.of(new SimpleGrantedAuthority("ROLE_PACIENTE")));

        mockMvc.perform(get("/api/reservas/pendientes-emision").with(authentication(autenticacion)))
                .andExpect(status().isForbidden());

        verifyNoInteractions(reservaService);
    }
}
