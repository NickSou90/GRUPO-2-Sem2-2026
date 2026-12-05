package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.dto.ConsultaResumenDTO;
import com.grupo2_sem2_2026.medisync.dto.FiltroHistoriaClinica;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.model.DireccionOrden;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import com.grupo2_sem2_2026.medisync.service.HistoriaClinicaService;
import com.grupo2_sem2_2026.medisync.service.RegistroAccesosHistoriaClinicaService;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.time.LocalDate;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** RF-12 — GET /api/historia-clinica/mia. */
@WebMvcTest(HistoriaClinicaController.class)
@Import(WebSecurityConfig.class)
class ListarHistoriaClinicaControllerTest {

    private static final SesionDTO PACIENTE =
            new SesionDTO("jwt", null, "42", "ana@example.uy", "Ana Pérez", Perfil.PACIENTE);
    private static final SesionDTO MEDICO =
            new SesionDTO("jwt", null, "9", "marta@medisync.uy", "Marta Suárez", Perfil.MEDICO);

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private HistoriaClinicaService historiaClinicaService;
    @MockitoBean
    private RegistroAccesosHistoriaClinicaService registroAccesos;
    @MockitoBean
    private JwtDecoder supabaseJwtDecoder;
    @MockitoBean
    private AuthService authService;

    @Test
    void devuelveLaPaginaConElFormatoDelProyectoYPasaLosFiltros() throws Exception {
        when(historiaClinicaService.listarHistoriaClinica(any(), any(), any())).thenReturn(new PageImpl<>(
                List.of(new ConsultaResumenDTO(5L, LocalDate.of(2026, 11, 4), "Marta Suárez",
                        "Cardiología", "Hipertensión leve")),
                PageRequest.of(1, 5), 11));

        mockMvc.perform(get("/api/historia-clinica/mia")
                        .param("especialidadId", "3")
                        .param("desde", "2026-11-01")
                        .param("hasta", "2026-11-30")
                        .param("orden", "asc")
                        .param("pagina", "1")
                        .param("tamano", "5")
                        .with(authentication(sesion(PACIENTE, "PACIENTE"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.contenido[0].id").value(5))
                .andExpect(jsonPath("$.contenido[0].nombreMedico").value("Marta Suárez"))
                .andExpect(jsonPath("$.contenido[0].especialidad").value("Cardiología"))
                .andExpect(jsonPath("$.contenido[0].diagnostico").value("Hipertensión leve"))
                .andExpect(jsonPath("$.pagina").value(1))
                .andExpect(jsonPath("$.tamano").value(5))
                .andExpect(jsonPath("$.totalElementos").value(11));

        ArgumentCaptor<FiltroHistoriaClinica> filtro = ArgumentCaptor.forClass(FiltroHistoriaClinica.class);
        ArgumentCaptor<Pageable> pageable = ArgumentCaptor.forClass(Pageable.class);
        verify(historiaClinicaService).listarHistoriaClinica(eq(PACIENTE), filtro.capture(), pageable.capture());
        assertEquals(3L, filtro.getValue().especialidadId());
        assertEquals(LocalDate.of(2026, 11, 1), filtro.getValue().desde());
        assertEquals(LocalDate.of(2026, 11, 30), filtro.getValue().hasta());
        assertEquals(DireccionOrden.ASC, filtro.getValue().orden());
        assertNull(filtro.getValue().pacienteId());
        assertEquals(1, pageable.getValue().getPageNumber());
        assertEquals(5, pageable.getValue().getPageSize());
    }

    @Test
    void elPacienteIdDeLaQueryNoLlegaAlServicio() throws Exception {
        when(historiaClinicaService.listarHistoriaClinica(any(), any(), any())).thenReturn(new PageImpl<>(List.of()));

        mockMvc.perform(get("/api/historia-clinica/mia").param("pacienteId", "99")
                        .with(authentication(sesion(PACIENTE, "PACIENTE"))))
                .andExpect(status().isOk());

        ArgumentCaptor<FiltroHistoriaClinica> filtro = ArgumentCaptor.forClass(FiltroHistoriaClinica.class);
        verify(historiaClinicaService).listarHistoriaClinica(any(), filtro.capture(), any());
        assertNull(filtro.getValue().pacienteId());
    }

    @Test
    void parametrosInvalidosResponden400SinLlamarAlServicio() throws Exception {
        for (String[] parametro : new String[][]{
                {"orden", "arriba"}, {"tamano", "0"}, {"tamano", "101"}, {"pagina", "-1"}, {"desde", "04/11/2026"}}) {
            mockMvc.perform(get("/api/historia-clinica/mia").param(parametro[0], parametro[1])
                            .with(authentication(sesion(PACIENTE, "PACIENTE"))))
                    .andExpect(status().isBadRequest());
        }

        verifyNoInteractions(historiaClinicaService);
    }

    @Test
    void unRangoInvertidoDelServicioResponde400() throws Exception {
        when(historiaClinicaService.listarHistoriaClinica(any(), any(), any()))
                .thenThrow(new DatosInvalidosException("La fecha 'desde' no puede ser posterior a 'hasta'."));

        mockMvc.perform(get("/api/historia-clinica/mia")
                        .param("desde", "2026-11-30").param("hasta", "2026-11-01")
                        .with(authentication(sesion(PACIENTE, "PACIENTE"))))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.detail").value("La fecha 'desde' no puede ser posterior a 'hasta'."));
    }

    @Test
    void sinTokenResponde401YUnMedicoNoPuedeUsarLaRutaDelPaciente() throws Exception {
        mockMvc.perform(get("/api/historia-clinica/mia")).andExpect(status().isUnauthorized());
        mockMvc.perform(get("/api/historia-clinica/mia").with(authentication(sesion(MEDICO, "MEDICO"))))
                .andExpect(status().isForbidden());

        verifyNoInteractions(historiaClinicaService);
    }

    private static Authentication sesion(SesionDTO sesion, String rol) {
        return UsernamePasswordAuthenticationToken.authenticated(
                sesion, null, List.of(new SimpleGrantedAuthority("ROLE_" + rol)));
    }
}
