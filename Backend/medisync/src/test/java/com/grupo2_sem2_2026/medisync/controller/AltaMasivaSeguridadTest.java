package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.dto.ReporteImportacionDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import com.grupo2_sem2_2026.medisync.service.CatalogoService;
import com.grupo2_sem2_2026.medisync.service.UsuarioService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Las altas masivas por CSV son solo del administrador y la cadena de seguridad lo exige en la ruta real. */
@WebMvcTest(CsvImportController.class)
@Import(WebSecurityConfig.class)
class AltaMasivaSeguridadTest {

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private CatalogoService catalogoService;
    @MockitoBean
    private UsuarioService usuarioService;
    @MockitoBean
    private JwtDecoder supabaseJwtDecoder;
    @MockitoBean
    private AuthService authService;

    private final MockMultipartFile archivo =
            new MockMultipartFile("archivo", "pacientes.csv", "text/csv", "cedula,nombre,apellido,email".getBytes());

    /** Todas las rutas de /api/altaMasiva y el verbo con que se usan. */
    private static final String[] IMPORTACIONES = {"especialidad", "paciente", "consultorios", "usuario"};

    @Test
    void ningunPerfilQueNoSeaAdministradorPuedeUsarNingunaRuta() throws Exception {
        for (Perfil perfil : new Perfil[]{Perfil.PACIENTE, Perfil.MEDICO, Perfil.FUNCIONARIO}) {
            for (String ruta : IMPORTACIONES) {
                mockMvc.perform(multipart("/api/altaMasiva/" + ruta).file(archivo).with(authentication(sesion(perfil))))
                        .andExpect(status().isForbidden());
            }
            mockMvc.perform(get("/api/altaMasiva/formatos").with(authentication(sesion(perfil))))
                    .andExpect(status().isForbidden());
        }

        verifyNoInteractions(catalogoService, usuarioService);
    }

    @Test
    void sinTokenNingunaRutaResponde401() throws Exception {
        for (String ruta : IMPORTACIONES) {
            mockMvc.perform(multipart("/api/altaMasiva/" + ruta).file(archivo)).andExpect(status().isUnauthorized());
        }
        mockMvc.perform(get("/api/altaMasiva/formatos")).andExpect(status().isUnauthorized());

        verifyNoInteractions(catalogoService, usuarioService);
    }

    @Test
    void elAdministradorSigueImportando() throws Exception {
        when(catalogoService.importarPacientesCsv(any())).thenReturn(new ReporteImportacionDTO(1, 1, List.of()));

        mockMvc.perform(multipart("/api/altaMasiva/paciente").file(archivo)
                        .with(authentication(sesion(Perfil.ADMINISTRADOR))))
                .andExpect(status().isOk());
    }

    private static Authentication sesion(Perfil perfil) {
        SesionDTO sesion = new SesionDTO("jwt", null, "1", "x@medisync.uy", "X", perfil);
        return UsernamePasswordAuthenticationToken.authenticated(
                sesion, null, List.of(new SimpleGrantedAuthority("ROLE_" + perfil.name())));
    }
}
