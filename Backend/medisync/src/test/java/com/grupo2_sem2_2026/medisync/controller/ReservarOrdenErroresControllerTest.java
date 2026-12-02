package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.CapacidadTurnoAgotadaException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.PaseRequeridoException;
import com.grupo2_sem2_2026.medisync.exception.ReservaNoPermitidaException;
import com.grupo2_sem2_2026.medisync.exception.TurnoInexistenteException;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import com.grupo2_sem2_2026.medisync.service.ReservaService;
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
import org.springframework.test.web.servlet.ResultActions;

import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * Los errores de POST /api/reservas (RF-08) salen con el formato único de la API
 * (GlobalExceptionHandler: status, title, detail, type e instance), igual que el resto.
 */
@WebMvcTest(ReservaController.class)
@Import(WebSecurityConfig.class)
class ReservarOrdenErroresControllerTest {

    private static final SesionDTO PACIENTE =
            new SesionDTO("jwt", null, "42", "ana@example.uy", "Ana Pérez", Perfil.PACIENTE);

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private ReservaService reservaService;
    @MockitoBean
    private JwtDecoder supabaseJwtDecoder;
    @MockitoBean
    private AuthService authService;

    @Test
    void datosInvalidosResponde400ConElFormatoUnico() throws Exception {
        when(reservaService.reservarOrden(any(), any()))
                .thenThrow(new DatosInvalidosException("El turno y la fecha son obligatorios."));

        reservar().andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.type").value("https://medisync.com/errors/datos-invalidos"))
                .andExpect(jsonPath("$.detail").value("El turno y la fecha son obligatorios."))
                .andExpect(jsonPath("$.instance").value("/api/reservas"));
    }

    @Test
    void turnoNoDisponibleResponde404ConElFormatoUnico() throws Exception {
        when(reservaService.reservarOrden(any(), any()))
                .thenThrow(new TurnoInexistenteException("El turno solicitado no existe."));

        reservar().andExpect(status().isNotFound())
                .andExpect(jsonPath("$.type").value("https://medisync.com/errors/turno-inexistente"))
                .andExpect(jsonPath("$.detail").value("El turno solicitado no existe."));
    }

    @Test
    void cupoPaseYReglasDeNegocioResponden409ConElFormatoUnico() throws Exception {
        when(reservaService.reservarOrden(any(), any()))
                .thenThrow(new CapacidadTurnoAgotadaException("El turno no tiene cupos disponibles para esa fecha."))
                .thenThrow(new PaseRequeridoException("La especialidad requiere un pase habilitado y vigente."))
                .thenThrow(new ReservaNoPermitidaException("Ya tienes una reserva para ese turno en esa fecha."));

        reservar().andExpect(status().isConflict())
                .andExpect(jsonPath("$.type").value("https://medisync.com/errors/capacidad-turno-agotada"));
        reservar().andExpect(status().isConflict())
                .andExpect(jsonPath("$.type").value("https://medisync.com/errors/pase-requerido"));
        reservar().andExpect(status().isConflict())
                .andExpect(jsonPath("$.type").value("https://medisync.com/errors/reserva-no-permitida"));
    }

    private ResultActions reservar() throws Exception {
        Authentication autenticacion = UsernamePasswordAuthenticationToken.authenticated(
                PACIENTE, null, List.of(new SimpleGrantedAuthority("ROLE_PACIENTE")));
        return mockMvc.perform(post("/api/reservas")
                .with(authentication(autenticacion))
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"turnoId\":18,\"fecha\":\"2026-11-02\"}"));
    }
}
