package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.dto.ConsultaResumenDTO;
import com.grupo2_sem2_2026.medisync.dto.FiltroHistoriaClinica;
import com.grupo2_sem2_2026.medisync.dto.ReservaParaConsultaDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import com.grupo2_sem2_2026.medisync.service.HistoriaClinicaService;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.security.access.AccessDeniedException;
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
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** RF-14 — GET /api/historia-clinica/pacientes/{pacienteId}. */
@WebMvcTest(HistoriaClinicaController.class)
@Import(WebSecurityConfig.class)
class HistoriaClinicaDelMedicoControllerTest {

    private static final SesionDTO MEDICO =
            new SesionDTO("jwt", null, "9", "marta@medisync.uy", "Marta Suárez", Perfil.MEDICO);
    private static final SesionDTO PACIENTE =
            new SesionDTO("jwt", null, "42", "ana@example.uy", "Ana Pérez", Perfil.PACIENTE);

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private HistoriaClinicaService historiaClinicaService;
    @MockitoBean
    private JwtDecoder supabaseJwtDecoder;
    @MockitoBean
    private AuthService authService;

    @Test
    void devuelveLaPaginaYPasaAlServicioElPacienteDeLaRuta() throws Exception {
        when(historiaClinicaService.listarHistoriaClinicaDePaciente(any(), any(), any())).thenReturn(new PageImpl<>(
                List.of(new ConsultaResumenDTO(5L, LocalDate.of(2026, 10, 4), "Luis Gómez",
                        "Cardiología", "Hipertensión leve")),
                PageRequest.of(0, 20), 1));

        mockMvc.perform(get("/api/historia-clinica/pacientes/42")
                        .param("desde", "2026-10-01")
                        .with(authentication(sesion(MEDICO, "MEDICO"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.contenido[0].id").value(5))
                .andExpect(jsonPath("$.contenido[0].nombreMedico").value("Luis Gómez"))
                .andExpect(jsonPath("$.totalElementos").value(1));

        ArgumentCaptor<FiltroHistoriaClinica> filtro = ArgumentCaptor.forClass(FiltroHistoriaClinica.class);
        verify(historiaClinicaService).listarHistoriaClinicaDePaciente(eq(MEDICO), filtro.capture(), any());
        assertEquals(42L, filtro.getValue().pacienteId());
        assertEquals(LocalDate.of(2026, 10, 1), filtro.getValue().desde());
    }

    @Test
    void pacienteSinRelacionConElMedicoResponde403() throws Exception {
        when(historiaClinicaService.listarHistoriaClinicaDePaciente(any(), any(), any()))
                .thenThrow(new AccessDeniedException("Solo podés consultar la historia clínica de tus pacientes."));

        mockMvc.perform(get("/api/historia-clinica/pacientes/42").with(authentication(sesion(MEDICO, "MEDICO"))))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.detail").value("Solo podés consultar la historia clínica de tus pacientes."));
    }

    @Test
    void sinTokenResponde401YOtroPerfilResponde403() throws Exception {
        mockMvc.perform(get("/api/historia-clinica/pacientes/42")).andExpect(status().isUnauthorized());
        mockMvc.perform(get("/api/historia-clinica/pacientes/42").with(authentication(sesion(PACIENTE, "PACIENTE"))))
                .andExpect(status().isForbidden());

        verifyNoInteractions(historiaClinicaService);
    }

    @Test
    void elMedicoListaLasReservasParaCrearConsulta() throws Exception {
        when(historiaClinicaService.listarReservasParaConsulta(any())).thenReturn(List.of(
                new ReservaParaConsultaDTO(73L, 11L, LocalDate.of(2026, 11, 2), LocalTime.of(9, 30), 4, 42L,
                        "Ana Pérez", "12345678", "Cardiología", "Consultorio 3", null)));

        mockMvc.perform(get("/api/consultas/pendientes").with(authentication(sesion(MEDICO, "MEDICO"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].reservaId").value(73))
                .andExpect(jsonPath("$[0].turnoId").value(11))
                .andExpect(jsonPath("$[0].fecha").value("2026-11-02"))
                .andExpect(jsonPath("$[0].hora").value("09:30:00"))
                .andExpect(jsonPath("$[0].nombrePaciente").value("Ana Pérez"))
                .andExpect(jsonPath("$[0].cedulaPaciente").value("12345678"));

        verify(historiaClinicaService).listarReservasParaConsulta(eq(MEDICO));
    }

    @Test
    void reservasParaConsultaEsSoloDelMedico() throws Exception {
        // la regla de /consultas/* admite PACIENTE: la específica tiene que ganarle
        mockMvc.perform(get("/api/consultas/pendientes").with(authentication(sesion(PACIENTE, "PACIENTE"))))
                .andExpect(status().isForbidden());
        mockMvc.perform(get("/api/consultas/pendientes")).andExpect(status().isUnauthorized());

        verifyNoInteractions(historiaClinicaService);
    }

    private static Authentication sesion(SesionDTO sesion, String rol) {
        return UsernamePasswordAuthenticationToken.authenticated(
                sesion, null, List.of(new SimpleGrantedAuthority("ROLE_" + rol)));
    }
}
