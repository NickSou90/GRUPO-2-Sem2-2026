package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.CuentaYaRegistradaException;
import com.grupo2_sem2_2026.medisync.exception.UsuarioInexistenteException;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.TipoBaja;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import com.grupo2_sem2_2026.medisync.service.UsuarioService;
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

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** RF-34: la baja de usuarios es solo del administrador y la cadena de seguridad lo exige. */
@WebMvcTest(UsuarioController.class)
@Import(WebSecurityConfig.class)
class BajaUsuarioControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private UsuarioService usuarioService;
    @MockitoBean
    private JwtDecoder supabaseJwtDecoder;
    @MockitoBean
    private AuthService authService;

    private Authentication sesion(Perfil perfil) {
        return UsernamePasswordAuthenticationToken.authenticated(
                new SesionDTO("jwt", null, "1", "u@medisync.uy", "Usuario", perfil), null,
                List.of(new SimpleGrantedAuthority("ROLE_" + perfil.name())));
    }

    @Test
    void administradorDaDeBajaYRecibe204() throws Exception {
        when(usuarioService.darBajaUsuario(any(SesionDTO.class), eq(10L))).thenReturn(TipoBaja.FISICA);

        mockMvc.perform(delete("/api/usuarios/10").with(authentication(sesion(Perfil.ADMINISTRADOR))))
                .andExpect(status().isNoContent());

        verify(usuarioService).darBajaUsuario(any(SesionDTO.class), eq(10L));
    }

    @Test
    void usuarioInexistenteDevuelve404() throws Exception {
        when(usuarioService.darBajaUsuario(any(SesionDTO.class), eq(99L))).thenThrow(new UsuarioInexistenteException("no existe"));

        mockMvc.perform(delete("/api/usuarios/99").with(authentication(sesion(Perfil.ADMINISTRADOR))))
                .andExpect(status().isNotFound());
    }

    @Test
    void rolesNoAdministradorRecibenForbidden() throws Exception {
        for (Perfil perfil : List.of(Perfil.FUNCIONARIO, Perfil.MEDICO, Perfil.PACIENTE)) {
            mockMvc.perform(delete("/api/usuarios/10").with(authentication(sesion(perfil))))
                    .andExpect(status().isForbidden());
        }
        verifyNoInteractions(usuarioService);
    }

    @Test
    void sinTokenRecibe401() throws Exception {
        mockMvc.perform(delete("/api/usuarios/10")).andExpect(status().isUnauthorized());
    }

    // --- reenvío de la activación (RF-27, D-024) -----------------------------

    @Test
    void administradorReenviaLaActivacionYRecibe204() throws Exception {
        mockMvc.perform(post("/api/usuarios/10/reenviar-activacion").with(authentication(sesion(Perfil.ADMINISTRADOR))))
                .andExpect(status().isNoContent());

        verify(usuarioService).reenviarActivacion(10L);
    }

    @Test
    void reenvioDeCuentaActivaDevuelve409() throws Exception {
        doThrow(new CuentaYaRegistradaException("La cuenta ya está activa."))
                .when(usuarioService).reenviarActivacion(10L);

        mockMvc.perform(post("/api/usuarios/10/reenviar-activacion").with(authentication(sesion(Perfil.ADMINISTRADOR))))
                .andExpect(status().isConflict());
    }

    @Test
    void reenvioDeUsuarioInexistenteDevuelve404() throws Exception {
        doThrow(new UsuarioInexistenteException("no existe")).when(usuarioService).reenviarActivacion(99L);

        mockMvc.perform(post("/api/usuarios/99/reenviar-activacion").with(authentication(sesion(Perfil.ADMINISTRADOR))))
                .andExpect(status().isNotFound());
    }
}
