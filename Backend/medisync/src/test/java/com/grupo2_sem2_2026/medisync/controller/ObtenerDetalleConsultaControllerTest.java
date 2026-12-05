package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.dto.ConsultaDetalleDTO;
import com.grupo2_sem2_2026.medisync.dto.EspecialidadDTO;
import com.grupo2_sem2_2026.medisync.dto.ReservaDetalleDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.ConsultaInexistenteException;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import com.grupo2_sem2_2026.medisync.service.HistoriaClinicaService;
import com.grupo2_sem2_2026.medisync.service.RegistroAccesosHistoriaClinicaService;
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
import java.util.List;

import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** RF-13 — GET /api/consultas/{id}. */
@WebMvcTest(HistoriaClinicaController.class)
@Import(WebSecurityConfig.class)
class ObtenerDetalleConsultaControllerTest {

    private static final SesionDTO PACIENTE =
            new SesionDTO("jwt", null, "42", "ana@example.uy", "Ana Pérez", Perfil.PACIENTE);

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
    void devuelve200ConElDetalleDeLaConsulta() throws Exception {
        when(historiaClinicaService.obtenerDetalleConsulta(PACIENTE, 5L)).thenReturn(new ConsultaDetalleDTO(
                5L, 73L, LocalDate.of(2026, 11, 4),
                new ReservaDetalleDTO.MedicoResumen(9L, "Marta", "Suárez"),
                new EspecialidadDTO(2L, "Cardiología", null, true),
                "Palpitaciones", "Hipertensión leve", "Enalapril 10 mg",
                "Control de presión semanal", null));

        mockMvc.perform(get("/api/consultas/5").with(authentication(sesion())))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(5))
                .andExpect(jsonPath("$.reservaId").value(73))
                .andExpect(jsonPath("$.fecha").value("2026-11-04"))
                .andExpect(jsonPath("$.medico.nombre").value("Marta"))
                .andExpect(jsonPath("$.especialidad.nombre").value("Cardiología"))
                .andExpect(jsonPath("$.motivoConsulta").value("Palpitaciones"))
                .andExpect(jsonPath("$.diagnostico").value("Hipertensión leve"))
                .andExpect(jsonPath("$.tratamientoIndicado").value("Enalapril 10 mg"))
                .andExpect(jsonPath("$.instruccionesSeguimiento").value("Control de presión semanal"))
                .andExpect(jsonPath("$.otrosDatos").doesNotExist());

        verify(historiaClinicaService).obtenerDetalleConsulta(PACIENTE, 5L);
    }

    @Test
    void consultaInexistenteOAjenaResponde404() throws Exception {
        when(historiaClinicaService.obtenerDetalleConsulta(PACIENTE, 99L))
                .thenThrow(new ConsultaInexistenteException("La consulta no existe."));

        mockMvc.perform(get("/api/consultas/99").with(authentication(sesion())))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.detail").value("La consulta no existe."));
    }

    @Test
    void sinTokenResponde401() throws Exception {
        mockMvc.perform(get("/api/consultas/5")).andExpect(status().isUnauthorized());

        verifyNoInteractions(historiaClinicaService);
    }

    @Test
    void identificadorNoNumericoResponde400() throws Exception {
        mockMvc.perform(get("/api/consultas/abc").with(authentication(sesion())))
                .andExpect(status().isBadRequest());

        verifyNoInteractions(historiaClinicaService);
    }

    private static Authentication sesion() {
        return UsernamePasswordAuthenticationToken.authenticated(
                PACIENTE, null, List.of(new SimpleGrantedAuthority("ROLE_PACIENTE")));
    }
}
