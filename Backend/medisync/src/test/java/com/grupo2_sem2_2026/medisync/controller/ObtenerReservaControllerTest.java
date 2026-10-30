package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.dto.ConsultorioDTO;
import com.grupo2_sem2_2026.medisync.dto.EspecialidadDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservaDetalleDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.ReservaInexistenteException;
import com.grupo2_sem2_2026.medisync.model.EstadoReserva;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import com.grupo2_sem2_2026.medisync.service.ReservaService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;

import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** RF-11 — GET /api/reservas/{id}. */
@WebMvcTest(ReservaController.class)
@Import(WebSecurityConfig.class)
class ObtenerReservaControllerTest {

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
    void devuelve200ConElDetalle() throws Exception {
        when(reservaService.obtenerReserva(PACIENTE, 73L)).thenReturn(new ReservaDetalleDTO(
                73L, EstadoReserva.RESERVADO, LocalDate.of(2026, 11, 4), LocalTime.of(14, 0), 3, 18L,
                new ReservaDetalleDTO.MedicoResumen(9L, "Marta", "Suárez"),
                new EspecialidadDTO(2L, "Cardiología", null, true),
                new ConsultorioDTO(5L, 3, 1, "Ala norte"),
                new ReservaDetalleDTO.PaseResumen(7L, LocalDate.of(2026, 12, 31))));

        mockMvc.perform(get("/api/reservas/73").with(authentication(sesion())))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(73))
                .andExpect(jsonPath("$.estado").value("RESERVADO"))
                .andExpect(jsonPath("$.fecha").value("2026-11-04"))
                .andExpect(jsonPath("$.hora").value("14:00:00"))
                .andExpect(jsonPath("$.numeroEnTurno").value(3))
                .andExpect(jsonPath("$.medico.nombre").value("Marta"))
                .andExpect(jsonPath("$.especialidad.nombre").value("Cardiología"))
                .andExpect(jsonPath("$.consultorio.numero").value(3))
                .andExpect(jsonPath("$.pase.fechaVencimiento").value("2026-12-31"));

        verify(reservaService).obtenerReserva(PACIENTE, 73L);
    }

    @Test
    void reservaInexistenteOAjenaResponde404() throws Exception {
        when(reservaService.obtenerReserva(PACIENTE, 99L))
                .thenThrow(new ReservaInexistenteException("La reserva no existe."));

        mockMvc.perform(get("/api/reservas/99").with(authentication(sesion())))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.detail").value("La reserva no existe."));
    }

    @Test
    void sinTokenResponde401() throws Exception {
        mockMvc.perform(get("/api/reservas/73")).andExpect(status().isUnauthorized());

        verifyNoInteractions(reservaService);
    }

    @Test
    void identificadorNoNumericoResponde400() throws Exception {
        mockMvc.perform(get("/api/reservas/abc").with(authentication(sesion())))
                .andExpect(status().isBadRequest());

        verifyNoInteractions(reservaService);
    }

    private static Authentication sesion() {
        return UsernamePasswordAuthenticationToken.authenticated(
                PACIENTE, null, List.of(new SimpleGrantedAuthority("ROLE_PACIENTE")));
    }
}
