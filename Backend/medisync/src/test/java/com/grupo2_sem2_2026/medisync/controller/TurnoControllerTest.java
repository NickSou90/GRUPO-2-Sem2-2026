package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.dto.DatosFormularioAltaDTO;
import com.grupo2_sem2_2026.medisync.dto.PreviewSuspensionDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.dto.SuspenderTurnoRequest;
import com.grupo2_sem2_2026.medisync.dto.TurnoDTO;
import com.grupo2_sem2_2026.medisync.exception.TurnoInexistenteException;
import com.grupo2_sem2_2026.medisync.model.DiaSemana;
import com.grupo2_sem2_2026.medisync.model.EstadoTurno;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.TipoSuspension;
import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import com.grupo2_sem2_2026.medisync.service.TurnoService;
import org.junit.jupiter.api.Test;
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

import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(TurnoController.class)
@Import(WebSecurityConfig.class)
class TurnoControllerTest {

    @Autowired
    private MockMvc mockMvc;

    /** Sesión que en producción arma la cadena de seguridad a partir del JWT. */
    private static final SesionDTO SESION =
            new SesionDTO("access-jwt", null, "1", "funcionario@medisync.uy", "Luis Gómez", Perfil.FUNCIONARIO);
    private static final Authentication AUTENTICACION = UsernamePasswordAuthenticationToken.authenticated(
            SESION, null, List.of(new SimpleGrantedAuthority("ROLE_FUNCIONARIO")));

    @MockitoBean
    private TurnoService turnoService;

    // dependencias de la cadena real (WebSecurityConfig); los tests autentican con authentication(...)
    @MockitoBean
    private JwtDecoder supabaseJwtDecoder;

    @MockitoBean
    private AuthService authService;
    @Test
    void altaResponde201YDelegaEnElServicio() throws Exception {
        when(turnoService.darAltaTurno(any(), any())).thenReturn(turno(51L, EstadoTurno.HABILITADO));

        mockMvc.perform(post("/api/turnos")
                        .with(authentication(AUTENTICACION))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "diaSemana":"LUNES","horaInicio":"09:00:00","horaFin":"12:00:00",
                                  "medicoId":17,"especialidadId":4,"consultorioId":2,"capacidadMaxima":12
                                }
                                """))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.id").value(51))
                .andExpect(jsonPath("$.estado").value("HABILITADO"));

        verify(turnoService).darAltaTurno(any(), any());
    }

    @Test
    void previewRespondeConLaFechaYElTipo() throws Exception {
        LocalDate fecha = LocalDate.of(2026, 10, 26);
        when(turnoService.previsualizarSuspension(SESION, 51L, TipoSuspension.TEMPORAL))
                .thenReturn(new PreviewSuspensionDTO(turno(51L, EstadoTurno.HABILITADO),
                        TipoSuspension.TEMPORAL, fecha, List.of(), "huella-prueba"));

        mockMvc.perform(post("/api/turnos/51/suspension/previsualizar")
                        .with(authentication(AUTENTICACION))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("\"TEMPORAL\""))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.tipo").value("TEMPORAL"))
                .andExpect(jsonPath("$.fechaEntradaEnVigor").value("2026-10-26"))
                .andExpect(jsonPath("$.huellaReservasConfirmadas").value("huella-prueba"));

        verify(turnoService).previsualizarSuspension(SESION, 51L, TipoSuspension.TEMPORAL);
    }

    @Test
    void confirmacionDelegaLaFechaAceptada() throws Exception {
        when(turnoService.suspenderTurno(any(), any()))
                .thenReturn(turno(51L, EstadoTurno.SUSPENDIDO_TEMPORAL));

        mockMvc.perform(post("/api/turnos/51/suspension/confirmar")
                        .with(authentication(AUTENTICACION))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"turnoId":51,"tipo":"TEMPORAL","fechaEnVigorConfirmada":"2026-10-26",
                                 "huellaReservasConfirmadas":"huella-prueba"}
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.estado").value("SUSPENDIDO_TEMPORAL"));

        verify(turnoService).suspenderTurno(any(), any(SuspenderTurnoRequest.class));
    }

    @Test
    void formularioAltaTieneEndpointPropio() throws Exception {
        when(turnoService.obtenerDatosFormularioAlta(SESION))
                .thenReturn(new DatosFormularioAltaDTO(List.of(), List.of(), List.of()));

        mockMvc.perform(get("/api/turnos/formulario-alta")
                        .with(authentication(AUTENTICACION)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.especialidades").isArray())
                .andExpect(jsonPath("$.consultorios").isArray())
                .andExpect(jsonPath("$.medicos").isArray());

        verify(turnoService).obtenerDatosFormularioAlta(SESION);
    }

    @Test
    void turnoInexistenteResponde404() throws Exception {
        when(turnoService.previsualizarSuspension(SESION, 999L, TipoSuspension.TEMPORAL))
                .thenThrow(new TurnoInexistenteException("El turno solicitado no existe."));

        mockMvc.perform(post("/api/turnos/999/suspension/previsualizar")
                        .with(authentication(AUTENTICACION))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("\"TEMPORAL\""))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.detail").value("El turno solicitado no existe."));
    }

    private TurnoDTO turno(Long id, EstadoTurno estado) {
        return new TurnoDTO(
                id, DiaSemana.LUNES, LocalTime.of(9, 0), LocalTime.NOON,
                17L, 4L, 2L, 12, estado
        );
    }
}
