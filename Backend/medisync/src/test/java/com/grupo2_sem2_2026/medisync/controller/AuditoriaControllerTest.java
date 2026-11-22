package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.dto.AuditoriaDTO;
import com.grupo2_sem2_2026.medisync.dto.AuditoriaFiltro;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.global.GlobalExceptionHandler;
import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import com.grupo2_sem2_2026.medisync.model.OperacionAuditoria;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.TipoActor;
import com.grupo2_sem2_2026.medisync.service.AuditoriaService;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import tools.jackson.databind.json.JsonMapper;

import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Listado de auditoría: solo el administrador, parámetros y forma de la respuesta. */
@WebMvcTest(AuditoriaController.class)
@Import({WebSecurityConfig.class, GlobalExceptionHandler.class})
class AuditoriaControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private AuditoriaService auditoriaService;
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
    void administradorObtieneLaPaginaConElFormatoDeLaApi() throws Exception {
        JsonMapper json = JsonMapper.builder().build();
        AuditoriaDTO registro = new AuditoriaDTO(9L, OffsetDateTime.parse("2026-11-07T16:00:00-03:00"),
                "public", "especialidad", OperacionAuditoria.UPDATE, json.readTree("{\"id\": 4}"),
                TipoActor.USUARIO, 12L, "Ana Pérez", null,
                json.readTree("{\"nombre\": \"Antes\"}"), json.readTree("{\"nombre\": \"Después\"}"));
        when(auditoriaService.listarAuditoria(any(), any()))
                .thenReturn(new PageImpl<>(List.of(registro), PageRequest.of(0, 20), 41));

        mockMvc.perform(get("/api/auditoria").with(authentication(sesion(Perfil.ADMINISTRADOR))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.totalElementos").value(41))
                .andExpect(jsonPath("$.pagina").value(0))
                .andExpect(jsonPath("$.tamano").value(20))
                .andExpect(jsonPath("$.contenido[0].id").value(9))
                .andExpect(jsonPath("$.contenido[0].tabla").value("especialidad"))
                .andExpect(jsonPath("$.contenido[0].operacion").value("UPDATE"))
                .andExpect(jsonPath("$.contenido[0].filaId.id").value(4))
                .andExpect(jsonPath("$.contenido[0].tipoActor").value("USUARIO"))
                .andExpect(jsonPath("$.contenido[0].usuarioId").value(12))
                .andExpect(jsonPath("$.contenido[0].actorNombre").value("Ana Pérez"))
                .andExpect(jsonPath("$.contenido[0].datosAnteriores.nombre").value("Antes"))
                .andExpect(jsonPath("$.contenido[0].datosNuevos.nombre").value("Después"))
                .andExpect(jsonPath("$.contenido[0].fechaRegistro").value("2026-11-07T16:00:00-03:00"));
    }

    @Test
    void laRutaInternaDeLaFotoNoSeEnviaAlCliente() throws Exception {
        AuditoriaDTO registro = new AuditoriaDTO(9L, OffsetDateTime.parse("2026-11-07T16:00:00-03:00"),
                "public", "especialidad", OperacionAuditoria.INSERT, null, TipoActor.USUARIO, 12L, "Ana Pérez",
                null, null, null, "12345678", Perfil.MEDICO, "https://firmada/12",
                "Especialidad Cardiología", Map.of("usuario:3", "Juan Pérez (CI 1)"), null, null, "12/foto.jpg");
        when(auditoriaService.listarAuditoria(any(), any())).thenReturn(new PageImpl<>(List.of(registro)));

        mockMvc.perform(get("/api/auditoria").with(authentication(sesion(Perfil.ADMINISTRADOR))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.contenido[0].actorUrlFoto").value("https://firmada/12"))
                .andExpect(jsonPath("$.contenido[0].actorPerfil").value("MEDICO"))
                .andExpect(jsonPath("$.contenido[0].actorRutaFoto").doesNotExist())
                .andExpect(jsonPath("$.contenido[0].objeto").value("Especialidad Cardiología"))
                .andExpect(jsonPath("$.contenido[0].referencias['usuario:3']").value("Juan Pérez (CI 1)"));
    }

    @Test
    void losParametrosLlegaranAlServicioComoFiltroYPagina() throws Exception {
        when(auditoriaService.listarAuditoria(any(), any())).thenReturn(new PageImpl<>(List.of()));

        mockMvc.perform(get("/api/auditoria")
                        .param("tabla", "usuario").param("operacion", "DELETE").param("usuarioId", "3")
                        .param("tipoActor", "USUARIO").param("filaId", "8")
                        .param("desde", "2026-11-01").param("hasta", "2026-11-30")
                        .param("orden", "asc").param("pagina", "2").param("tamano", "50")
                        .with(authentication(sesion(Perfil.ADMINISTRADOR))))
                .andExpect(status().isOk());

        ArgumentCaptor<AuditoriaFiltro> filtro = ArgumentCaptor.forClass(AuditoriaFiltro.class);
        ArgumentCaptor<Pageable> pagina = ArgumentCaptor.forClass(Pageable.class);
        verify(auditoriaService).listarAuditoria(filtro.capture(), pagina.capture());
        assertEquals(new AuditoriaFiltro("usuario", OperacionAuditoria.DELETE, 3L, TipoActor.USUARIO, 8L,
                LocalDate.of(2026, 11, 1), LocalDate.of(2026, 11, 30), DireccionOrden.ASC), filtro.getValue());
        assertEquals(PageRequest.of(2, 50), pagina.getValue());
    }

    @Test
    void usuarioYPerfilLleganAlFiltro() throws Exception {
        when(auditoriaService.listarAuditoria(any(), any())).thenReturn(new PageImpl<>(List.of()));

        mockMvc.perform(get("/api/auditoria").param("usuario", "pérez").param("perfil", "MEDICO")
                        .with(authentication(sesion(Perfil.ADMINISTRADOR))))
                .andExpect(status().isOk());

        ArgumentCaptor<AuditoriaFiltro> filtro = ArgumentCaptor.forClass(AuditoriaFiltro.class);
        verify(auditoriaService).listarAuditoria(filtro.capture(), any());
        assertEquals("pérez", filtro.getValue().usuario());
        assertEquals(Perfil.MEDICO, filtro.getValue().perfil());
    }

    @Test
    void unPerfilDesconocidoDevuelve400() throws Exception {
        mockMvc.perform(get("/api/auditoria").param("perfil", "ROBOT")
                        .with(authentication(sesion(Perfil.ADMINISTRADOR))))
                .andExpect(status().isBadRequest());
        verifyNoInteractions(auditoriaService);
    }

    @Test
    void sinParametrosPideLaPrimeraPaginaDeVeinte() throws Exception {
        when(auditoriaService.listarAuditoria(any(), any())).thenReturn(new PageImpl<>(List.of()));

        mockMvc.perform(get("/api/auditoria").with(authentication(sesion(Perfil.ADMINISTRADOR))))
                .andExpect(status().isOk());

        ArgumentCaptor<Pageable> pagina = ArgumentCaptor.forClass(Pageable.class);
        verify(auditoriaService).listarAuditoria(any(), pagina.capture());
        assertEquals(PageRequest.of(0, 20), pagina.getValue());
    }

    @Test
    void losDemasPerfilesRecibenElRechazoYNoLlegaAlServicio() throws Exception {
        for (Perfil perfil : List.of(Perfil.PACIENTE, Perfil.MEDICO, Perfil.FUNCIONARIO)) {
            mockMvc.perform(get("/api/auditoria").with(authentication(sesion(perfil))))
                    .andExpect(status().isForbidden());
        }
        verifyNoInteractions(auditoriaService);
    }

    @Test
    void sinTokenDevuelve401() throws Exception {
        mockMvc.perform(get("/api/auditoria")).andExpect(status().isUnauthorized());
        verifyNoInteractions(auditoriaService);
    }

    @Test
    void parametrosInvalidosDevuelven400() throws Exception {
        for (String[] invalido : new String[][] {
                {"operacion", "TRUNCATE"}, {"tipoActor", "ROBOT"}, {"usuarioId", "abc"},
                {"desde", "01/11/2026"}, {"orden", "arriba"}, {"pagina", "-1"}, {"tamano", "0"}, {"tamano", "101"}}) {
            mockMvc.perform(get("/api/auditoria").param(invalido[0], invalido[1])
                            .with(authentication(sesion(Perfil.ADMINISTRADOR))))
                    .andExpect(status().isBadRequest());
        }
        verifyNoInteractions(auditoriaService);
    }

    @Test
    void unFiltroInvalidoSegunElServicioDevuelve400() throws Exception {
        when(auditoriaService.listarAuditoria(any(), any()))
                .thenThrow(new DatosInvalidosException("Para filtrar por fila hay que indicar la tabla."));

        mockMvc.perform(get("/api/auditoria").param("filaId", "3")
                        .with(authentication(sesion(Perfil.ADMINISTRADOR))))
                .andExpect(status().isBadRequest());
    }
}
