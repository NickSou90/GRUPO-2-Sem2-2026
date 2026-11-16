package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.global.GlobalExceptionHandler;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import com.grupo2_sem2_2026.medisync.service.CatalogoService;
import com.grupo2_sem2_2026.medisync.service.EstadisticasService;
import com.grupo2_sem2_2026.medisync.service.TurnoService;
import com.grupo2_sem2_2026.medisync.service.UsuarioService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.data.domain.Page;
import org.springframework.http.MediaType;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.RequestPostProcessor;

import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;

/**
 * Matriz de acceso por rol de RF-22, RF-24 y RF-30 a RF-34. RF-22 es solo de funcionarios y
 * RF-32 a RF-34 solo de administradores. Los GET de RF-24, RF-30 y RF-31 los comparten otros
 * casos de uso (el paciente reserva con especialidades, consultorios y turnos en CU 2.2; el
 * médico filtra especialidades): quedan abiertos a cualquier sesión. Se prueba cada ruta con los
 * cuatro perfiles.
 */
@WebMvcTest({CatalogoController.class, UsuarioController.class, TurnoController.class, EstadisticasController.class})
@Import({WebSecurityConfig.class, GlobalExceptionHandler.class})
class MatrizRolesRequerimientosTest {

    @Autowired private MockMvc mockMvc;

    @MockitoBean private CatalogoService catalogoService;
    @MockitoBean private UsuarioService usuarioService;
    @MockitoBean private TurnoService turnoService;
    @MockitoBean private EstadisticasService estadisticasService;
    @MockitoBean private JwtDecoder supabaseJwtDecoder;
    @MockitoBean private AuthService authService;

    private RequestPostProcessor como(Perfil perfil) {
        Authentication auth = UsernamePasswordAuthenticationToken.authenticated(
                new SesionDTO("jwt", null, "1", "u@medisync.uy", "Usuario", perfil), null,
                List.of(new SimpleGrantedAuthority("ROLE_" + perfil.name())));
        return authentication(auth);
    }

    private void verificar(String descripcion, Perfil unicoPermitido,
            java.util.function.Function<RequestPostProcessor, org.springframework.test.web.servlet.RequestBuilder> peticion)
            throws Exception {
        for (Perfil perfil : Perfil.values()) {
            int status = mockMvc.perform(peticion.apply(como(perfil))).andReturn().getResponse().getStatus();
            if (perfil == unicoPermitido) {
                org.junit.jupiter.api.Assertions.assertNotEquals(403, status, descripcion + " debe permitir a " + perfil);
                org.junit.jupiter.api.Assertions.assertNotEquals(401, status, descripcion + " debe permitir a " + perfil);
            } else {
                assertEquals(403, status, descripcion + " debe prohibir a " + perfil);
            }
        }
        assertEquals(401, mockMvc.perform(peticion.apply(r -> r)).andReturn().getResponse().getStatus(),
                descripcion + " sin token");
    }

    private void verificarAbiertoATodos(String descripcion,
            java.util.function.Function<RequestPostProcessor, org.springframework.test.web.servlet.RequestBuilder> peticion)
            throws Exception {
        for (Perfil perfil : Perfil.values()) {
            int status = mockMvc.perform(peticion.apply(como(perfil))).andReturn().getResponse().getStatus();
            assertEquals(200, status, descripcion + " debe permitir a " + perfil);
        }
        assertEquals(401, mockMvc.perform(peticion.apply(r -> r)).andReturn().getResponse().getStatus(),
                descripcion + " sin token");
    }

    @Test
    void rf30ListadoDeEspecialidadesAbiertoATodaSesion() throws Exception {
        when(catalogoService.listarEspecialidades(any(), any())).thenReturn(Page.empty());
        verificarAbiertoATodos("GET /especialidades", a -> get("/api/especialidades").with(a));
    }

    @Test
    void rf31ListadoDeConsultoriosAbiertoATodaSesion() throws Exception {
        when(catalogoService.listarConsultorios(any(), any())).thenReturn(Page.empty());
        verificarAbiertoATodos("GET /consultorios", a -> get("/api/consultorios").with(a));
    }

    @Test
    void rf32EstadisticasSoloAdministrador() throws Exception {
        verificar("GET /estadisticas/reservas-por-mes", Perfil.ADMINISTRADOR,
                a -> get("/api/estadisticas/reservas-por-mes").with(a));
    }

    @Test
    void rf33ListadoDeUsuariosSoloAdministrador() throws Exception {
        when(usuarioService.listarUsuarios(any(), any())).thenReturn(Page.empty());
        verificar("GET /usuarios", Perfil.ADMINISTRADOR, a -> get("/api/usuarios").with(a));
    }

    @Test
    void rf34BajaDeUsuariosSoloAdministrador() throws Exception {
        verificar("DELETE /usuarios/{id}", Perfil.ADMINISTRADOR, a -> delete("/api/usuarios/7").with(a));
    }

    @Test
    void rf27ReenvioDeActivacionSoloAdministrador() throws Exception {
        verificar("POST /usuarios/{id}/reenviar-activacion", Perfil.ADMINISTRADOR,
                a -> post("/api/usuarios/7/reenviar-activacion").with(a));
    }

    @Test
    void rf24TurnosPorConsultorioAbiertoATodaSesion() throws Exception {
        when(turnoService.listarTurnosPorConsultorio(any(), any(), any(), any())).thenReturn(Page.empty());
        verificarAbiertoATodos("GET /turnos", a -> get("/api/turnos").param("consultorioId", "1").with(a));
    }

    @Test
    void rf24SinConsultorioIdResponde400() throws Exception {
        int status = mockMvc.perform(get("/api/turnos").with(como(Perfil.FUNCIONARIO))).andReturn().getResponse().getStatus();
        assertEquals(400, status);
    }

    @Test
    void listadoGeneralDeTurnosSoloFuncionario() throws Exception {
        when(turnoService.listarTodosLosTurnos(any(), any(), any(), any())).thenReturn(Page.empty());
        verificar("GET /turnos/todos", Perfil.FUNCIONARIO, a -> get("/api/turnos/todos").with(a));
    }

    @Test
    void cu22TurnosHabilitadosYAgendaAbiertosATodaSesion() throws Exception {
        when(turnoService.listarTurnosHabilitados(any(), any())).thenReturn(Page.empty());
        when(turnoService.agendaDeLote(any(), any(), any(), any())).thenReturn(java.util.List.of());
        verificarAbiertoATodos("GET /turnos/habilitados", a -> get("/api/turnos/habilitados").with(a));
        verificarAbiertoATodos("GET /turnos/agenda", a -> get("/api/turnos/agenda").param("turnoIds", "1").with(a));
    }

    @Test
    void rf22HabilitarTurnoSoloFuncionario() throws Exception {
        verificar("POST /turnos/{id}/habilitacion", Perfil.FUNCIONARIO,
                a -> post("/api/turnos/5/habilitacion").contentType(MediaType.APPLICATION_JSON).content("{}").with(a));
    }
}
