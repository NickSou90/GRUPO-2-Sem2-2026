package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.CancelacionFueraDePlazoException;
import com.grupo2_sem2_2026.medisync.exception.ReservaInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.ReservaNoCancelableException;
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

import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** RF-09 — DELETE /api/reservas/{id}. */
@WebMvcTest(ReservaController.class)
@Import(WebSecurityConfig.class)
class CancelarReservaControllerTest {

    private static final SesionDTO PACIENTE =
            new SesionDTO("jwt", null, "42", "ana@example.uy", "Ana Pérez", Perfil.PACIENTE);
    private static final SesionDTO FUNCIONARIO =
            new SesionDTO("jwt", null, "7", "luis@medisync.uy", "Luis Gómez", Perfil.FUNCIONARIO);

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private ReservaService reservaService;

    // dependencias de la cadena real (WebSecurityConfig)
    @MockitoBean
    private JwtDecoder supabaseJwtDecoder;
    @MockitoBean
    private AuthService authService;

    @Test
    void cancelaYResponde204SinCuerpo() throws Exception {
        mockMvc.perform(delete("/api/reservas/73").with(authentication(sesion(PACIENTE, "PACIENTE"))))
                .andExpect(status().isNoContent())
                .andExpect(content().string(""));

        verify(reservaService).cancelarReserva(PACIENTE, 73L);
    }

    @Test
    void reservaInexistenteResponde404() throws Exception {
        doThrow(new ReservaInexistenteException("La reserva no existe."))
                .when(reservaService).cancelarReserva(any(), eq(99L));

        mockMvc.perform(delete("/api/reservas/99").with(authentication(sesion(PACIENTE, "PACIENTE"))))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.detail").value("La reserva no existe."));
    }

    @Test
    void fueraDePlazoResponde409() throws Exception {
        doThrow(new CancelacionFueraDePlazoException("Solo se puede cancelar con al menos 48 horas de antelación a la consulta."))
                .when(reservaService).cancelarReserva(any(), eq(73L));

        mockMvc.perform(delete("/api/reservas/73").with(authentication(sesion(PACIENTE, "PACIENTE"))))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.type").value("https://medisync.com/errors/cancelacion-fuera-de-plazo"));
    }

    @Test
    void reservaYaCanceladaOEmitidaResponde409() throws Exception {
        doThrow(new ReservaNoCancelableException("La reserva ya fue cancelada."))
                .when(reservaService).cancelarReserva(any(), eq(73L));

        mockMvc.perform(delete("/api/reservas/73").with(authentication(sesion(PACIENTE, "PACIENTE"))))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.detail").value("La reserva ya fue cancelada."));
    }

    @Test
    void sinTokenResponde401() throws Exception {
        mockMvc.perform(delete("/api/reservas/73")).andExpect(status().isUnauthorized());

        verifyNoInteractions(reservaService);
    }

    @Test
    void unFuncionarioNoPuedeCancelarResponde403() throws Exception {
        mockMvc.perform(delete("/api/reservas/73").with(authentication(sesion(FUNCIONARIO, "FUNCIONARIO"))))
                .andExpect(status().isForbidden());

        verifyNoInteractions(reservaService);
    }

    @Test
    void identificadorNoNumericoResponde400No500() throws Exception {
        mockMvc.perform(delete("/api/reservas/abc").with(authentication(sesion(PACIENTE, "PACIENTE"))))
                .andExpect(status().isBadRequest());

        verifyNoInteractions(reservaService);
    }

    private static Authentication sesion(SesionDTO sesion, String rol) {
        return UsernamePasswordAuthenticationToken.authenticated(
                sesion, null, List.of(new SimpleGrantedAuthority("ROLE_" + rol)));
    }
}
