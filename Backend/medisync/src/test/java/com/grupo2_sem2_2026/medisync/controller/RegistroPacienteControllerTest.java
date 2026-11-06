package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.dto.RegistroPacienteRequest;
import com.grupo2_sem2_2026.medisync.dto.RegistroPacienteResponse;
import com.grupo2_sem2_2026.medisync.exception.CuentaYaRegistradaException;
import com.grupo2_sem2_2026.medisync.exception.FallaServicioAuthException;
import com.grupo2_sem2_2026.medisync.exception.PacienteInexistenteException;
import com.grupo2_sem2_2026.medisync.global.GlobalExceptionHandler;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import com.grupo2_sem2_2026.medisync.service.UsuarioService;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.mockito.ArgumentCaptor;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(controllers = {UsuarioController.class, PacienteController.class})
@Import({WebSecurityConfig.class, GlobalExceptionHandler.class})
class RegistroPacienteControllerTest {
    private static final String SOLICITUD = """
            {"ci":"12345678","email":"paciente@example.com","password":"Clave-2026"}
            """;

    @Autowired
    MockMvc mvc;
    @MockitoBean
    UsuarioService usuarios;
    @MockitoBean
    AuthService auth;
    @MockitoBean
    JwtDecoder jwt;

    @ParameterizedTest
    @ValueSource(strings = {"/api/usuarios/registro-paciente", "/api/pacientes/registro"})
    void registraSinSesionYDevuelve201SinCredenciales(String ruta) throws Exception {
        when(usuarios.registrarPaciente(any())).thenReturn(
                new RegistroPacienteResponse(42L, "Paciente", "Prueba", "paciente@example.com"));
        mvc.perform(post(ruta).contentType(MediaType.APPLICATION_JSON).content(SOLICITUD)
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
        verify(jwt, never()).decode(anyString());
        verifyNoInteractions(auth);
    }

    @ParameterizedTest
    @ValueSource(strings = {"/api/usuarios/registro-paciente", "/api/pacientes/registro"})
    void pacienteFueraDelPadronDevuelve404(String ruta) throws Exception {
        when(usuarios.registrarPaciente(any())).thenThrow(new PacienteInexistenteException("No se pudieron validar los datos."));
        mvc.perform(post(ruta).contentType(MediaType.APPLICATION_JSON).content(SOLICITUD))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.detail").value("No se pudieron validar los datos."));
    }

    @ParameterizedTest
    @ValueSource(strings = {"/api/usuarios/registro-paciente", "/api/pacientes/registro"})
    void cuentaDuplicadaDevuelve409(String ruta) throws Exception {
        when(usuarios.registrarPaciente(any())).thenThrow(new CuentaYaRegistradaException("Ya existe una cuenta."));
        mvc.perform(post(ruta).contentType(MediaType.APPLICATION_JSON).content(SOLICITUD))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.detail").value("Ya existe una cuenta."));
    }

    @ParameterizedTest
    @ValueSource(strings = {"/api/usuarios/registro-paciente", "/api/pacientes/registro"})
    void falloDeAuthNoConfirmaUnaCuenta(String ruta) throws Exception {
        when(usuarios.registrarPaciente(any())).thenThrow(new FallaServicioAuthException("Auth no disponible."));
        mvc.perform(post(ruta).contentType(MediaType.APPLICATION_JSON).content(SOLICITUD))
                .andExpect(status().is(ruta.startsWith("/api/usuarios/") ? 503 : 502));
    }

    @ParameterizedTest
    @ValueSource(strings = {"/api/usuarios/registro-paciente", "/api/pacientes/registro"})
    void jsonInvalidoNoLlegaAlServicio(String ruta) throws Exception {
        mvc.perform(post(ruta).contentType(MediaType.APPLICATION_JSON).content("{"))
                .andExpect(status().isBadRequest());
        verifyNoInteractions(usuarios);
    }
}
