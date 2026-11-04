package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.dto.ReservasMesDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.global.GlobalExceptionHandler;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import com.grupo2_sem2_2026.medisync.service.EstadisticasService;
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

import java.time.Month;
import java.util.List;

import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** RF-32: estadística de reservas por mes, solo para el administrador. */
@WebMvcTest(EstadisticasController.class)
@Import({WebSecurityConfig.class, GlobalExceptionHandler.class})
class EstadisticasControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private EstadisticasService estadisticasService;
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
    void administradorObtieneLasReservasPorMes() throws Exception {
        when(estadisticasService.reservasPorMes(2026))
                .thenReturn(List.of(new ReservasMesDTO(Month.JANUARY, 4), new ReservasMesDTO(Month.FEBRUARY, 0)));

        mockMvc.perform(get("/api/estadisticas/reservas-por-mes").param("anio", "2026")
                        .with(authentication(sesion(Perfil.ADMINISTRADOR))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].mes").value(1))
                .andExpect(jsonPath("$[0].cantidadReservas").value(4))
                .andExpect(jsonPath("$[1].cantidadReservas").value(0));
    }

    @Test
    void anioInvalidoDevuelve400() throws Exception {
        when(estadisticasService.reservasPorMes(1900)).thenThrow(new DatosInvalidosException("año inválido"));

        mockMvc.perform(get("/api/estadisticas/reservas-por-mes").param("anio", "1900")
                        .with(authentication(sesion(Perfil.ADMINISTRADOR))))
                .andExpect(status().isBadRequest());
    }

    @Test
    void sinAnioUsaElAnioActual() throws Exception {
        mockMvc.perform(get("/api/estadisticas/reservas-por-mes")
                        .with(authentication(sesion(Perfil.ADMINISTRADOR))))
                .andExpect(status().isOk());

        verify(estadisticasService).reservasPorMes(java.time.LocalDate.now().getYear());
    }

    @Test
    void otrosRolesRecibenForbidden() throws Exception {
        mockMvc.perform(get("/api/estadisticas/reservas-por-mes")
                        .with(authentication(sesion(Perfil.FUNCIONARIO))))
                .andExpect(status().isForbidden());

        verifyNoInteractions(estadisticasService);
    }

    @Test
    void sinTokenRecibe401() throws Exception {
        mockMvc.perform(get("/api/estadisticas/reservas-por-mes"))
                .andExpect(status().isUnauthorized());
    }
}
