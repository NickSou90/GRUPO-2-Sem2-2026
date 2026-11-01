package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.dto.AnuncioDTO;
import com.grupo2_sem2_2026.medisync.dto.PublicarAnuncioRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import com.grupo2_sem2_2026.medisync.service.CarteleraService;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.time.LocalDateTime;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** RF-06 — GET /api/anuncios. */
@WebMvcTest(CarteleraController.class)
@Import(WebSecurityConfig.class)
class CarteleraControllerTest {

    private static final SesionDTO PACIENTE =
            new SesionDTO("jwt", null, "42", "ana@example.uy", "Ana Pérez", Perfil.PACIENTE);
    private static final SesionDTO MEDICO =
            new SesionDTO("jwt", null, "9", "marta@medisync.uy", "Marta Suárez", Perfil.MEDICO);

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private CarteleraService carteleraService;
    @MockitoBean
    private JwtDecoder supabaseJwtDecoder;
    @MockitoBean
    private AuthService authService;

    @Test
    void devuelveLaPaginaConElFormatoDelProyecto() throws Exception {
        when(carteleraService.listarAnuncios(any())).thenReturn(new PageImpl<>(
                List.of(new AnuncioDTO(7L, "Vacunación antigripal", "Desde el lunes.",
                        List.of("https://proyecto.supabase.co/storage/v1/object/public/anuncios/a.jpg"),
                        LocalDateTime.of(2026, 10, 30, 10, 30), "Lucía Pérez")),
                PageRequest.of(1, 5), 6));

        mockMvc.perform(get("/api/anuncios").param("pagina", "1").param("tamano", "5")
                        .with(authentication(sesion(PACIENTE, "PACIENTE"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.contenido[0].id").value(7))
                .andExpect(jsonPath("$.contenido[0].titulo").value("Vacunación antigripal"))
                .andExpect(jsonPath("$.contenido[0].urlsImagenes[0]")
                        .value("https://proyecto.supabase.co/storage/v1/object/public/anuncios/a.jpg"))
                .andExpect(jsonPath("$.contenido[0].autorNombre").value("Lucía Pérez"))
                .andExpect(jsonPath("$.pagina").value(1))
                .andExpect(jsonPath("$.tamano").value(5))
                .andExpect(jsonPath("$.totalElementos").value(6));

        ArgumentCaptor<Pageable> pageable = ArgumentCaptor.forClass(Pageable.class);
        verify(carteleraService).listarAnuncios(pageable.capture());
        assertEquals(1, pageable.getValue().getPageNumber());
        assertEquals(5, pageable.getValue().getPageSize());
    }

    @Test
    void cualquierPerfilAutenticadoPuedeVerLaCartelera() throws Exception {
        when(carteleraService.listarAnuncios(any())).thenReturn(new PageImpl<>(List.of()));

        mockMvc.perform(get("/api/anuncios").with(authentication(sesion(MEDICO, "MEDICO"))))
                .andExpect(status().isOk());
    }

    @Test
    void sinTokenResponde401() throws Exception {
        mockMvc.perform(get("/api/anuncios")).andExpect(status().isUnauthorized());

        verifyNoInteractions(carteleraService);
    }

    @Test
    void parametrosDePaginacionInvalidosResponden400SinLlamarAlServicio() throws Exception {
        for (String[] parametro : new String[][]{{"tamano", "0"}, {"tamano", "101"}, {"pagina", "-1"}}) {
            mockMvc.perform(get("/api/anuncios").param(parametro[0], parametro[1])
                            .with(authentication(sesion(PACIENTE, "PACIENTE"))))
                    .andExpect(status().isBadRequest());
        }

        verifyNoInteractions(carteleraService);
    }

    @Test
    void unFuncionarioPublicaConMultipartYRecibe201() throws Exception {
        SesionDTO funcionario = new SesionDTO("jwt", null, "3", "lucia@medisync.uy", "Lucía Pérez", Perfil.FUNCIONARIO);
        when(carteleraService.publicarAnuncio(any(), any())).thenReturn(new AnuncioDTO(
                99L, "Vacunación", null, List.of("https://cdn/a.jpg"), LocalDateTime.of(2026, 10, 30, 10, 30),
                "Lucía Pérez"));

        mockMvc.perform(multipart("/api/anuncios")
                        .file(new MockMultipartFile("imagenes", "a.jpg", "image/jpeg", new byte[]{1}))
                        .file(new MockMultipartFile("imagenes", "b.png", "image/png", new byte[]{2}))
                        .param("titulo", "Vacunación")
                        .with(authentication(sesion(funcionario, "FUNCIONARIO"))))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.id").value(99));

        ArgumentCaptor<PublicarAnuncioRequest> request = ArgumentCaptor.forClass(PublicarAnuncioRequest.class);
        verify(carteleraService).publicarAnuncio(eq(funcionario), request.capture());
        assertEquals("Vacunación", request.getValue().titulo());
        assertEquals(2, request.getValue().imagenes().size());
    }

    @Test
    void soloElFuncionarioPuedePublicar() throws Exception {
        SesionDTO admin = new SesionDTO("jwt", null, "5", "admin@medisync.uy", "Admin", Perfil.ADMINISTRADOR);
        mockMvc.perform(multipart("/api/anuncios").param("titulo", "x")
                        .with(authentication(sesion(admin, "ADMINISTRADOR"))))
                .andExpect(status().isForbidden());
        mockMvc.perform(multipart("/api/anuncios").param("titulo", "x")
                        .with(authentication(sesion(PACIENTE, "PACIENTE"))))
                .andExpect(status().isForbidden());
        mockMvc.perform(multipart("/api/anuncios").param("titulo", "x")).andExpect(status().isUnauthorized());

        verifyNoInteractions(carteleraService);
    }

    private static Authentication sesion(SesionDTO sesion, String rol) {
        return UsernamePasswordAuthenticationToken.authenticated(
                sesion, null, List.of(new SimpleGrantedAuthority("ROLE_" + rol)));
    }
}
