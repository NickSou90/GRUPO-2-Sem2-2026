package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.dto.EspecialidadDTO;
import com.grupo2_sem2_2026.medisync.dto.EspecialidadFiltro;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import com.grupo2_sem2_2026.medisync.service.CatalogoService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.data.domain.PageImpl;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** RF-18 — el médico lista especialidades por nombre y ve si requieren pase. */
@WebMvcTest(CatalogoController.class)
@Import(WebSecurityConfig.class)
class EspecialidadesDelMedicoControllerTest {

    private static final SesionDTO MEDICO =
            new SesionDTO("jwt", null, "9", "marta@medisync.uy", "Marta Suárez", Perfil.MEDICO);
    private static final Authentication AUTENTICACION = UsernamePasswordAuthenticationToken.authenticated(
            MEDICO, null, List.of(new SimpleGrantedAuthority("ROLE_MEDICO")));

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private CatalogoService catalogoService;
    @MockitoBean
    private JwtDecoder supabaseJwtDecoder;
    @MockitoBean
    private AuthService authService;

    @Test
    void elMedicoFiltraPorNombreYVeSiRequierePase() throws Exception {
        when(catalogoService.listarEspecialidades(eq(new EspecialidadFiltro("cardio", null, null)), any()))
                .thenReturn(new PageImpl<>(List.of(new EspecialidadDTO(2L, "Cardiología", null, true))));

        mockMvc.perform(get("/api/especialidades").param("nombre", "cardio")
                        .with(authentication(AUTENTICACION)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.contenido[0].nombre").value("Cardiología"))
                .andExpect(jsonPath("$.contenido[0].requierePase").value(true));
    }

    @Test
    void sinTokenResponde401() throws Exception {
        mockMvc.perform(get("/api/especialidades")).andExpect(status().isUnauthorized());
    }
}
