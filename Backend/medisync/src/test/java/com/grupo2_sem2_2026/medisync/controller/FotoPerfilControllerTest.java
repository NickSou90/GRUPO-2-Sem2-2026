package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.dto.FotoPerfilDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.FallaServicioStorageException;
import com.grupo2_sem2_2026.medisync.global.GlobalExceptionHandler;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import com.grupo2_sem2_2026.medisync.service.FotoPerfilService;
import com.grupo2_sem2_2026.medisync.service.ImagenesDePrueba;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.EnumSource;
import org.mockito.ArgumentCaptor;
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
import org.springframework.web.multipart.MultipartFile;

import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Foto de perfil propia: /api/usuarios/perfil/foto. */
@WebMvcTest(FotoPerfilController.class)
@Import({WebSecurityConfig.class, GlobalExceptionHandler.class})
class FotoPerfilControllerTest {

    private static final SesionDTO PACIENTE =
            new SesionDTO("jwt", null, "42", "ana@example.uy", "Ana Pérez", Perfil.PACIENTE);
    private static final String FIRMADA = "https://proyecto.supabase.co/storage/v1/object/sign/perfiles/u?token=t";

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private FotoPerfilService fotoPerfilService;
    @MockitoBean
    private JwtDecoder supabaseJwtDecoder;
    @MockitoBean
    private AuthService authService;

    private static MockMultipartFile foto() {
        return new MockMultipartFile("foto", "yo.png", "image/png", ImagenesDePrueba.png());
    }

    private static Authentication sesion(Perfil perfil) {
        SesionDTO s = new SesionDTO("jwt", null, "42", "x@example.uy", "X", perfil);
        return UsernamePasswordAuthenticationToken.authenticated(
                s, null, List.of(new SimpleGrantedAuthority("ROLE_" + perfil.name())));
    }

    private static org.springframework.test.web.servlet.request.MockMultipartHttpServletRequestBuilder put(
            MockMultipartFile archivo) {
        return (org.springframework.test.web.servlet.request.MockMultipartHttpServletRequestBuilder)
                multipart(org.springframework.http.HttpMethod.PUT, "/api/usuarios/perfil/foto")
                        .file(archivo);
    }

    // ------------------------------------------------------ no autenticado

    @Test
    void sinTokenLosTresEndpointsResponden401() throws Exception {
        mockMvc.perform(get("/api/usuarios/perfil/foto")).andExpect(status().isUnauthorized());
        mockMvc.perform(put(foto())).andExpect(status().isUnauthorized());
        mockMvc.perform(delete("/api/usuarios/perfil/foto")).andExpect(status().isUnauthorized());

        verifyNoInteractions(fotoPerfilService);
    }

    // ------------------------------------------------------ autenticado

    @ParameterizedTest
    @EnumSource(Perfil.class)
    void cualquierRolAutenticadoCargaSuPropiaFotoYRecibeUrlFirmadaNoPublica(Perfil perfil) throws Exception {
        when(fotoPerfilService.cargar(any(), any())).thenReturn(new FotoPerfilDTO(FIRMADA));

        mockMvc.perform(put(foto()).with(authentication(sesion(perfil))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.url").value(FIRMADA))
                .andExpect(content().string(org.hamcrest.Matchers.not(
                        org.hamcrest.Matchers.containsString("/object/public/"))));
    }

    @Test
    void laOperacionSeAtaAlaSesionAunqueElClienteMandeOtroId() throws Exception {
        when(fotoPerfilService.cargar(any(), any())).thenReturn(new FotoPerfilDTO(FIRMADA));

        mockMvc.perform(put(foto()).param("usuarioId", "99").param("id", "99")
                        .header("X-Usuario-Id", "99")
                        .with(authentication(sesion(Perfil.PACIENTE))))
                .andExpect(status().isOk());

        ArgumentCaptor<SesionDTO> sesion = ArgumentCaptor.forClass(SesionDTO.class);
        ArgumentCaptor<MultipartFile> archivo = ArgumentCaptor.forClass(MultipartFile.class);
        verify(fotoPerfilService).cargar(sesion.capture(), archivo.capture());
        assertEquals("42", sesion.getValue().usuarioId());
        assertEquals("foto", archivo.getValue().getName());
    }

    @Test
    void noExistenRutasParaOperarSobreLaFotoDeOtroUsuario() throws Exception {
        mockMvc.perform(get("/api/usuarios/99/foto").with(authentication(sesion(Perfil.PACIENTE))))
                .andExpect(status().isNotFound());
        mockMvc.perform(delete("/api/usuarios/99/foto").with(authentication(sesion(Perfil.PACIENTE))))
                .andExpect(status().isNotFound());
        mockMvc.perform(multipart(org.springframework.http.HttpMethod.PUT, "/api/usuarios/99/foto").file(foto())
                        .with(authentication(sesion(Perfil.PACIENTE))))
                .andExpect(status().isNotFound());

        verifyNoInteractions(fotoPerfilService);
    }

    @Test
    void obtenerDevuelveLaUrlFirmadaDelUsuarioAutenticado() throws Exception {
        when(fotoPerfilService.obtener(any())).thenReturn(new FotoPerfilDTO(FIRMADA));

        mockMvc.perform(get("/api/usuarios/perfil/foto").with(authentication(sesion(Perfil.MEDICO))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.url").value(FIRMADA));
    }

    @Test
    void eliminarResponde204() throws Exception {
        mockMvc.perform(delete("/api/usuarios/perfil/foto").with(authentication(sesion(Perfil.FUNCIONARIO))))
                .andExpect(status().isNoContent());

        verify(fotoPerfilService).eliminar(any());
    }

    // ------------------------------------------------------ errores visibles

    @Test
    void unArchivoInvalidoResponde400ConElMotivo() throws Exception {
        when(fotoPerfilService.cargar(any(), any()))
                .thenThrow(new DatosInvalidosException("La foto de perfil puede pesar hasta 2 MB."));

        mockMvc.perform(put(foto()).with(authentication(sesion(Perfil.PACIENTE))))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.detail").value("La foto de perfil puede pesar hasta 2 MB."));
    }

    @Test
    void unaFallaDeStorageResponde502SinFiltrarSecretos() throws Exception {
        when(fotoPerfilService.cargar(any(), any()))
                .thenThrow(new FallaServicioStorageException("No fue posible comunicarse con Supabase Storage."));

        mockMvc.perform(put(foto()).with(authentication(sesion(Perfil.PACIENTE))))
                .andExpect(status().isBadGateway())
                .andExpect(content().string(org.hamcrest.Matchers.not(
                        org.hamcrest.Matchers.containsString("sb_secret"))));
    }
}
