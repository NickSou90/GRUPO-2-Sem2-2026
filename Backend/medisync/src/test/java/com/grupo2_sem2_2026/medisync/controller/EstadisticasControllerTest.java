package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.dto.OcupacionCuposDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservasCanceladasDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservasMesDTO;
import com.grupo2_sem2_2026.medisync.dto.UsoCanalesDTO;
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

import java.time.LocalDate;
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

    @Test
    void administradorObtieneLasReservasCanceladasDelPeriodo() throws Exception {
        when(estadisticasService.reservasCanceladas(LocalDate.of(2026, 1, 1), LocalDate.of(2026, 3, 31)))
                .thenReturn(new ReservasCanceladasDTO(20, 5));

        mockMvc.perform(get("/api/estadisticas/reservas-canceladas")
                        .param("desde", "2026-01-01").param("hasta", "2026-03-31")
                        .with(authentication(sesion(Perfil.ADMINISTRADOR))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.totalReservas").value(20))
                .andExpect(jsonPath("$.canceladas").value(5));
    }

    @Test
    void reservasCanceladasSinFechasDevuelve400() throws Exception {
        mockMvc.perform(get("/api/estadisticas/reservas-canceladas")
                        .with(authentication(sesion(Perfil.ADMINISTRADOR))))
                .andExpect(status().isBadRequest());

        verifyNoInteractions(estadisticasService);
    }

    @Test
    void administradorObtieneLaOcupacionDeCupos() throws Exception {
        when(estadisticasService.ocupacionCupos(LocalDate.of(2026, 1, 1), LocalDate.of(2026, 1, 31)))
                .thenReturn(new OcupacionCuposDTO(100, 40));

        mockMvc.perform(get("/api/estadisticas/ocupacion-cupos")
                        .param("desde", "2026-01-01").param("hasta", "2026-01-31")
                        .with(authentication(sesion(Perfil.ADMINISTRADOR))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.cuposOfrecidos").value(100))
                .andExpect(jsonPath("$.cuposReservados").value(40));
    }

    @Test
    void administradorObtieneElUsoDeCanales() throws Exception {
        when(estadisticasService.usoCanales()).thenReturn(new UsoCanalesDTO(10, 3, 2, 4, 1));

        mockMvc.perform(get("/api/estadisticas/uso-canales")
                        .with(authentication(sesion(Perfil.ADMINISTRADOR))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.totalPacientes").value(10))
                .andExpect(jsonPath("$.soloWeb").value(3))
                .andExpect(jsonPath("$.soloMovil").value(2))
                .andExpect(jsonPath("$.ambas").value(4))
                .andExpect(jsonPath("$.ninguna").value(1));
    }

    @Test
    void otrosRolesNoVenLasNuevasEstadisticas() throws Exception {
        mockMvc.perform(get("/api/estadisticas/uso-canales")
                        .with(authentication(sesion(Perfil.PACIENTE))))
                .andExpect(status().isForbidden());
        mockMvc.perform(get("/api/estadisticas/ocupacion-cupos")
                        .param("desde", "2026-01-01").param("hasta", "2026-01-31")
                        .with(authentication(sesion(Perfil.MEDICO))))
                .andExpect(status().isForbidden());

        verifyNoInteractions(estadisticasService);
    }
}
