package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.dto.EstadoPrivacidadDTO;
import com.grupo2_sem2_2026.medisync.dto.RegistroPacienteRequest;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.dto.RegistroPacienteResponse;
import com.grupo2_sem2_2026.medisync.exception.CuentaYaRegistradaException;
import com.grupo2_sem2_2026.medisync.exception.FallaServicioAuthException;
import com.grupo2_sem2_2026.medisync.exception.PacienteInexistenteException;
import com.grupo2_sem2_2026.medisync.global.GlobalExceptionHandler;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import com.grupo2_sem2_2026.medisync.service.PrivacidadPacienteService;
import com.grupo2_sem2_2026.medisync.service.UsuarioService;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.time.OffsetDateTime;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.mockito.ArgumentMatchers.eq;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(controllers = PacienteController.class)
@Import({WebSecurityConfig.class, GlobalExceptionHandler.class})
class RegistroPacienteControllerTest {
    private static final String SOLICITUD = """
            {"ci":"12345678","email":"paciente@example.com","password":"Clave-2026","aceptaPrivacidad":true}
            """;

    @Autowired
    MockMvc mvc;
    @MockitoBean
    UsuarioService usuarios;
    @MockitoBean
    PrivacidadPacienteService privacidad;
    @MockitoBean
    AuthService auth;
    @MockitoBean
    JwtDecoder jwt;

    @Test
    void registraSinSesionYDevuelve201SinCredenciales() throws Exception {
        when(usuarios.registrarPaciente(any())).thenReturn(
                new RegistroPacienteResponse(42L, "Paciente", "Prueba", "paciente@example.com"));
        mvc.perform(post("/api/pacientes/registro").contentType(MediaType.APPLICATION_JSON).content(SOLICITUD)
                        .header("Authorization", "Bearer token-vencido"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.usuarioId").value(42))
                .andExpect(jsonPath("$.nombre").value("Paciente"))
                .andExpect(jsonPath("$.email").value("paciente@example.com"))
                .andExpect(jsonPath("$.password").doesNotExist())
                .andExpect(jsonPath("$.accessToken").doesNotExist());
        var request = ArgumentCaptor.forClass(RegistroPacienteRequest.class);
        verify(usuarios).registrarPaciente(request.capture());
        assertEquals("12345678", request.getValue().cedula());
        assertEquals(Boolean.TRUE, request.getValue().aceptaPrivacidad());
        verify(jwt, never()).decode(anyString());
        verifyNoInteractions(auth);
    }

    @Test
    void pacienteFueraDelPadronDevuelve404() throws Exception {
        when(usuarios.registrarPaciente(any())).thenThrow(new PacienteInexistenteException("No se pudieron validar los datos."));
        mvc.perform(post("/api/pacientes/registro").contentType(MediaType.APPLICATION_JSON).content(SOLICITUD))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.detail").value("No se pudieron validar los datos."));
    }

    @Test
    void cuentaDuplicadaDevuelve409() throws Exception {
        when(usuarios.registrarPaciente(any())).thenThrow(new CuentaYaRegistradaException("Ya existe una cuenta."));
        mvc.perform(post("/api/pacientes/registro").contentType(MediaType.APPLICATION_JSON).content(SOLICITUD))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.detail").value("Ya existe una cuenta."));
    }

    @Test
    void falloDeAuthNoConfirmaUnaCuenta() throws Exception {
        when(usuarios.registrarPaciente(any())).thenThrow(new FallaServicioAuthException("Auth no disponible."));
        mvc.perform(post("/api/pacientes/registro").contentType(MediaType.APPLICATION_JSON).content(SOLICITUD))
                .andExpect(status().isBadGateway());
    }

    @Test
    void jsonInvalidoNoLlegaAlServicio() throws Exception {
        mvc.perform(post("/api/pacientes/registro").contentType(MediaType.APPLICATION_JSON).content("{"))
                .andExpect(status().isBadRequest());
        verifyNoInteractions(usuarios);
    }

    // ------------------------------------------------- política de privacidad (V20)

    private static final SesionDTO PACIENTE =
            new SesionDTO("jwt", null, "42", "ana@example.uy", "Ana Pérez", Perfil.PACIENTE);

    @Test
    void elPacienteConsultaYAceptaLaPoliticaDePrivacidad() throws Exception {
        when(privacidad.estado(eq(PACIENTE))).thenReturn(
                new EstadoPrivacidadDTO("2026-12-04", null, null, true));
        when(privacidad.aceptar(eq(PACIENTE))).thenReturn(new EstadoPrivacidadDTO(
                "2026-12-04", "2026-12-04", OffsetDateTime.parse("2026-12-04T13:00:00Z"), false));

        mvc.perform(get("/api/pacientes/privacidad").with(authentication(sesion(PACIENTE, "PACIENTE"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.versionVigente").value("2026-12-04"))
                .andExpect(jsonPath("$.pendiente").value(true));
        mvc.perform(post("/api/pacientes/privacidad/aceptacion").with(authentication(sesion(PACIENTE, "PACIENTE"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.versionAceptada").value("2026-12-04"))
                .andExpect(jsonPath("$.pendiente").value(false));
    }

    @Test
    void laPoliticaDePrivacidadEsSoloDelPaciente() throws Exception {
        SesionDTO medico = new SesionDTO("jwt", null, "9", "m@medisync.uy", "Marta", Perfil.MEDICO);

        mvc.perform(get("/api/pacientes/privacidad")).andExpect(status().isUnauthorized());
        mvc.perform(get("/api/pacientes/privacidad").with(authentication(sesion(medico, "MEDICO"))))
                .andExpect(status().isForbidden());
        mvc.perform(post("/api/pacientes/privacidad/aceptacion").with(authentication(sesion(medico, "MEDICO"))))
                .andExpect(status().isForbidden());
        verifyNoInteractions(privacidad);
    }

    private static Authentication sesion(SesionDTO sesion, String rol) {
        return UsernamePasswordAuthenticationToken.authenticated(
                sesion, null, List.of(new SimpleGrantedAuthority("ROLE_" + rol)));
    }
}
