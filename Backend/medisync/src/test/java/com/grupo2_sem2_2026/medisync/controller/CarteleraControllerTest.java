package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.dto.AnuncioDTO;
import com.grupo2_sem2_2026.medisync.dto.EditarAnuncioRequest;
import com.grupo2_sem2_2026.medisync.dto.MedioAnuncioDTO;
import com.grupo2_sem2_2026.medisync.dto.MedioAnuncioDTO.TipoMedio;
import com.grupo2_sem2_2026.medisync.dto.PublicarAnuncioRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.AnuncioInexistenteException;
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
import org.springframework.http.HttpMethod;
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
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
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
                        LocalDateTime.of(2026, 10, 30, 10, 30), "Lucía Pérez", List.of())),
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
    void cualquieraPuedeVerLaCarteleraSinAutenticarse() throws Exception {
        when(carteleraService.listarAnuncios(any())).thenReturn(new PageImpl<>(List.of()));

        mockMvc.perform(get("/api/anuncios"))
                .andExpect(status().isOk());

        verify(carteleraService).listarAnuncios(any());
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
                "Lucía Pérez", List.of()));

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

    @Test
    void unFuncionarioEditaConMultipartPorPut() throws Exception {
        SesionDTO funcionario = new SesionDTO("jwt", null, "3", "lucia@medisync.uy", "Lucía Pérez", Perfil.FUNCIONARIO);
        when(carteleraService.editarAnuncio(any(), eq(7L), any())).thenReturn(new AnuncioDTO(
                7L, "Nuevo", null, List.of("https://cdn/c/2.mp4"), LocalDateTime.of(2026, 10, 30, 10, 30),
                "Lucía Pérez", List.of(new MedioAnuncioDTO("c/2.mp4", "https://cdn/c/2.mp4", TipoMedio.VIDEO))));

        mockMvc.perform(multipart(HttpMethod.PUT, "/api/anuncios/7")
                        .file(new MockMultipartFile("archivos", "v.mp4", "video/mp4", new byte[]{1}))
                        .param("titulo", "Nuevo")
                        .param("rutasAEliminar", "c/0.jpg", "c/1.png")
                        .with(authentication(sesion(funcionario, "FUNCIONARIO"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.medios[0].ruta").value("c/2.mp4"))
                .andExpect(jsonPath("$.medios[0].tipo").value("VIDEO"));

        ArgumentCaptor<EditarAnuncioRequest> request = ArgumentCaptor.forClass(EditarAnuncioRequest.class);
        verify(carteleraService).editarAnuncio(eq(funcionario), eq(7L), request.capture());
        assertEquals("Nuevo", request.getValue().titulo());
        assertEquals(List.of("c/0.jpg", "c/1.png"), request.getValue().rutasAEliminar());
        assertEquals(1, request.getValue().archivosNuevos().size());
    }

    @Test
    void unFuncionarioEliminaYRecibe204() throws Exception {
        SesionDTO funcionario = new SesionDTO("jwt", null, "3", "lucia@medisync.uy", "Lucía Pérez", Perfil.FUNCIONARIO);

        mockMvc.perform(delete("/api/anuncios/7").with(authentication(sesion(funcionario, "FUNCIONARIO"))))
                .andExpect(status().isNoContent());

        verify(carteleraService).eliminarAnuncio(funcionario, 7L);
    }

    @Test
    void eliminarUnAnuncioInexistenteResponde404() throws Exception {
        SesionDTO funcionario = new SesionDTO("jwt", null, "3", "lucia@medisync.uy", "Lucía Pérez", Perfil.FUNCIONARIO);
        doThrow(new AnuncioInexistenteException("No existe el anuncio 7."))
                .when(carteleraService).eliminarAnuncio(funcionario, 7L);

        mockMvc.perform(delete("/api/anuncios/7").with(authentication(sesion(funcionario, "FUNCIONARIO"))))
                .andExpect(status().isNotFound());
    }

    @Test
    void soloElFuncionarioPuedeEditarOEliminar() throws Exception {
        SesionDTO admin = new SesionDTO("jwt", null, "5", "admin@medisync.uy", "Admin", Perfil.ADMINISTRADOR);
        for (Authentication otro : List.of(sesion(admin, "ADMINISTRADOR"), sesion(PACIENTE, "PACIENTE"))) {
            mockMvc.perform(multipart(HttpMethod.PUT, "/api/anuncios/7").param("titulo", "x")
                            .with(authentication(otro)))
                    .andExpect(status().isForbidden());
            mockMvc.perform(delete("/api/anuncios/7").with(authentication(otro)))
                    .andExpect(status().isForbidden());
        }
        mockMvc.perform(multipart(HttpMethod.PUT, "/api/anuncios/7").param("titulo", "x"))
                .andExpect(status().isUnauthorized());
        mockMvc.perform(delete("/api/anuncios/7")).andExpect(status().isUnauthorized());

        verifyNoInteractions(carteleraService);
    }

    private static Authentication sesion(SesionDTO sesion, String rol) {
        return UsernamePasswordAuthenticationToken.authenticated(
                sesion, null, List.of(new SimpleGrantedAuthority("ROLE_" + rol)));
    }
}
