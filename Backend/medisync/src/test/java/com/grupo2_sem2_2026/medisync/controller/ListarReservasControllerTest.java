package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.dto.ConsultorioDTO;
import com.grupo2_sem2_2026.medisync.dto.EspecialidadDTO;
import com.grupo2_sem2_2026.medisync.dto.FiltroReservasPaciente;
import com.grupo2_sem2_2026.medisync.dto.ReservaDetalleDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import com.grupo2_sem2_2026.medisync.model.EstadoReserva;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import com.grupo2_sem2_2026.medisync.service.ReservaService;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** RF-10 — GET /api/reservas. */
@WebMvcTest(ReservaController.class)
@Import(WebSecurityConfig.class)
class ListarReservasControllerTest {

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
    void devuelveLaPaginaConElFormatoDelProyectoYPasaLosFiltros() throws Exception {
        ReservaDetalleDTO item = new ReservaDetalleDTO(
                73L, EstadoReserva.RESERVADO, LocalDate.of(2026, 11, 4), LocalTime.of(14, 0), 3, 18L,
                new ReservaDetalleDTO.MedicoResumen(9L, "Marta", "Suárez"),
                new EspecialidadDTO(2L, "Cardiología", null, true),
                new ConsultorioDTO(5L, 3, 1, null), null);
        when(reservaService.listarReservas(any(), any(), any()))
                .thenReturn(new PageImpl<>(List.of(item), org.springframework.data.domain.PageRequest.of(1, 5), 11));

        mockMvc.perform(get("/api/reservas")
                        .param("especialidadId", "2")
                        .param("desde", "2026-11-01")
                        .param("hasta", "2026-11-30")
                        .param("orden", "asc")
                        .param("pagina", "1")
                        .param("tamano", "5")
                        .with(authentication(sesion())))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.contenido[0].id").value(73))
                .andExpect(jsonPath("$.contenido[0].especialidad.nombre").value("Cardiología"))
                .andExpect(jsonPath("$.pagina").value(1))
                .andExpect(jsonPath("$.tamano").value(5))
                .andExpect(jsonPath("$.totalElementos").value(11));

        ArgumentCaptor<FiltroReservasPaciente> filtro = ArgumentCaptor.forClass(FiltroReservasPaciente.class);
        ArgumentCaptor<Pageable> pageable = ArgumentCaptor.forClass(Pageable.class);
        verify(reservaService).listarReservas(org.mockito.ArgumentMatchers.eq(PACIENTE), filtro.capture(), pageable.capture());
        assertEquals(2L, filtro.getValue().especialidadId());
        assertEquals(LocalDate.of(2026, 11, 1), filtro.getValue().desde());
        assertEquals(LocalDate.of(2026, 11, 30), filtro.getValue().hasta());
        assertEquals(DireccionOrden.ASC, filtro.getValue().orden());
        assertEquals(1, pageable.getValue().getPageNumber());
        assertEquals(5, pageable.getValue().getPageSize());
    }

    @Test
    void sinParametrosUsaLosValoresPorDefecto() throws Exception {
        when(reservaService.listarReservas(any(), any(), any())).thenReturn(new PageImpl<>(List.of()));

        mockMvc.perform(get("/api/reservas").with(authentication(sesion())))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.contenido").isEmpty())
                .andExpect(jsonPath("$.totalElementos").value(0));

        ArgumentCaptor<FiltroReservasPaciente> filtro = ArgumentCaptor.forClass(FiltroReservasPaciente.class);
        ArgumentCaptor<Pageable> pageable = ArgumentCaptor.forClass(Pageable.class);
        verify(reservaService).listarReservas(any(), filtro.capture(), pageable.capture());
        assertNull(filtro.getValue().especialidadId());
        assertNull(filtro.getValue().orden());
        assertEquals(0, pageable.getValue().getPageNumber());
        assertEquals(20, pageable.getValue().getPageSize());
    }

    @Test
    void parametrosInvalidosResponden400SinLlamarAlServicio() throws Exception {
        mockMvc.perform(get("/api/reservas").param("orden", "arriba").with(authentication(sesion())))
                .andExpect(status().isBadRequest());
        mockMvc.perform(get("/api/reservas").param("tamano", "0").with(authentication(sesion())))
                .andExpect(status().isBadRequest());
        mockMvc.perform(get("/api/reservas").param("tamano", "101").with(authentication(sesion())))
                .andExpect(status().isBadRequest());
        mockMvc.perform(get("/api/reservas").param("pagina", "-1").with(authentication(sesion())))
                .andExpect(status().isBadRequest());
        mockMvc.perform(get("/api/reservas").param("desde", "04/11/2026").with(authentication(sesion())))
                .andExpect(status().isBadRequest());

        verifyNoInteractions(reservaService);
    }

    @Test
    void unRangoInvertidoDelServicioResponde400() throws Exception {
        when(reservaService.listarReservas(any(), any(), any()))
                .thenThrow(new DatosInvalidosException("La fecha 'desde' no puede ser posterior a 'hasta'."));

        mockMvc.perform(get("/api/reservas")
                        .param("desde", "2026-11-30").param("hasta", "2026-11-01")
                        .with(authentication(sesion())))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.detail").value("La fecha 'desde' no puede ser posterior a 'hasta'."));
    }

    @Test
    void sinTokenResponde401() throws Exception {
        mockMvc.perform(get("/api/reservas")).andExpect(status().isUnauthorized());

        verifyNoInteractions(reservaService);
    }

    private static Authentication sesion() {
        return UsernamePasswordAuthenticationToken.authenticated(
                PACIENTE, null, List.of(new SimpleGrantedAuthority("ROLE_PACIENTE")));
    }
}
