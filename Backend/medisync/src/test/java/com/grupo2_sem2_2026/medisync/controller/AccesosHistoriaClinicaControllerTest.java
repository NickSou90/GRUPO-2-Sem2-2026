package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.dto.AccesoHistoriaClinicaDTO;
import com.grupo2_sem2_2026.medisync.dto.AntecedentesPacienteDTO;
import com.grupo2_sem2_2026.medisync.dto.FiltroAccesosHistoriaClinica;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.ConsultaInexistenteException;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.model.RecursoHistoriaClinica;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import com.grupo2_sem2_2026.medisync.service.HistoriaClinicaService;
import com.grupo2_sem2_2026.medisync.service.RegistroAccesosHistoriaClinicaService;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.data.domain.Page;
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
import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyBoolean;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** V19 — Registro de lecturas de historia clínica y sus dos listados. */
@WebMvcTest(HistoriaClinicaController.class)
@Import(WebSecurityConfig.class)
class AccesosHistoriaClinicaControllerTest {

    private static final SesionDTO MEDICO =
            new SesionDTO("jwt", null, "9", "marta@medisync.uy", "Marta Suárez", Perfil.MEDICO);
    private static final SesionDTO PACIENTE =
            new SesionDTO("jwt", null, "42", "ana@example.uy", "Ana Pérez", Perfil.PACIENTE);
    private static final SesionDTO ADMIN =
            new SesionDTO("jwt", null, "1", "admin@medisync.uy", "Admin", Perfil.ADMINISTRADOR);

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

    // ------------------------------------------------------------ registro de lecturas

    @Test
    void laHistoriaLeidaPorElMedicoQuedaRegistradaComoConcedida() throws Exception {
        when(historiaClinicaService.listarHistoriaClinicaDePaciente(any(), any(), any()))
                .thenReturn(new PageImpl<>(List.of(), PageRequest.of(0, 20), 0));

        mockMvc.perform(get("/api/historia-clinica/pacientes/42").with(authentication(sesion(MEDICO, "MEDICO"))))
                .andExpect(status().isOk());

        verify(registroAccesos).registrar(MEDICO, RecursoHistoriaClinica.HISTORIA, 42L, null, true);
    }

    @Test
    void unIntentoDenegadoQuedaRegistradoYLaRespuestaSigueSiendo403() throws Exception {
        when(historiaClinicaService.listarHistoriaClinicaDePaciente(any(), any(), any()))
                .thenThrow(new AccessDeniedException("Solo puedes consultar la historia clínica de tus pacientes."));

        mockMvc.perform(get("/api/historia-clinica/pacientes/42").with(authentication(sesion(MEDICO, "MEDICO"))))
                .andExpect(status().isForbidden());

        verify(registroAccesos).registrar(MEDICO, RecursoHistoriaClinica.HISTORIA, 42L, null, false);
    }

    @Test
    void losAntecedentesTambienSeRegistran() throws Exception {
        when(historiaClinicaService.obtenerAntecedentes(any(), eq(42L)))
                .thenReturn(new AntecedentesPacienteDTO(List.of("Asma"), List.of()));

        mockMvc.perform(get("/api/historia-clinica/pacientes/42/antecedentes")
                        .with(authentication(sesion(MEDICO, "MEDICO"))))
                .andExpect(status().isOk());

        verify(registroAccesos).registrar(MEDICO, RecursoHistoriaClinica.ANTECEDENTES, 42L, null, true);
    }

    @Test
    void elDetalleDeUnaConsultaAjenaQuedaRegistradoComoDenegadoYResponde404() throws Exception {
        when(historiaClinicaService.obtenerDetalleConsulta(any(), eq(7L)))
                .thenThrow(new ConsultaInexistenteException("La consulta no existe."));

        mockMvc.perform(get("/api/consultas/7").with(authentication(sesion(MEDICO, "MEDICO"))))
                .andExpect(status().isNotFound());

        verify(registroAccesos).registrar(eq(MEDICO), eq(RecursoHistoriaClinica.CONSULTA), isNull(), eq(7L), eq(false));
    }

    @Test
    void unErrorAlRegistrarNoCambiaLaRespuestaDeLaLectura() throws Exception {
        when(historiaClinicaService.obtenerAntecedentes(any(), eq(42L)))
                .thenReturn(new AntecedentesPacienteDTO(List.of("Asma"), List.of()));
        doThrow(new IllegalStateException("base caída"))
                .when(registroAccesos).registrar(any(), any(), any(), any(), anyBoolean());

        mockMvc.perform(get("/api/historia-clinica/pacientes/42/antecedentes")
                        .with(authentication(sesion(MEDICO, "MEDICO"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.enfermedades[0]").value("Asma"));
    }

    // ------------------------------------------------------------ listados

    @Test
    void elAdministradorListaLosAccesosConFiltros() throws Exception {
        when(registroAccesos.listar(any(), any(), any())).thenReturn(pagina(acceso(false)));

        mockMvc.perform(get("/api/historia-clinica/accesos")
                        .param("pacienteId", "42")
                        .param("pacienteCi", "10000004")
                        .param("permitido", "false")
                        .param("desde", "2026-12-01")
                        .with(authentication(sesion(ADMIN, "ADMINISTRADOR"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.contenido[0].usuarioNombre").value("Marta Suárez"))
                .andExpect(jsonPath("$.contenido[0].recurso").value("HISTORIA"))
                .andExpect(jsonPath("$.contenido[0].permitido").value(false))
                .andExpect(jsonPath("$.totalElementos").value(1));

        ArgumentCaptor<FiltroAccesosHistoriaClinica> filtro = ArgumentCaptor.forClass(FiltroAccesosHistoriaClinica.class);
        verify(registroAccesos).listar(filtro.capture(), eq("10000004"), any());
        assertEquals(new FiltroAccesosHistoriaClinica(42L, null, false, LocalDate.of(2026, 12, 1), null),
                filtro.getValue());
    }

    @Test
    void elPacienteVeQuienConsultoSuHistoria() throws Exception {
        when(registroAccesos.listarDelPaciente(eq(PACIENTE), any())).thenReturn(pagina(acceso(true)));

        mockMvc.perform(get("/api/historia-clinica/mia/accesos").with(authentication(sesion(PACIENTE, "PACIENTE"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.contenido[0].usuarioNombre").value("Marta Suárez"))
                .andExpect(jsonPath("$.contenido[0].perfil").value("MEDICO"));
    }

    @Test
    void cadaListadoEsSoloDeSuPerfil() throws Exception {
        mockMvc.perform(get("/api/historia-clinica/accesos")).andExpect(status().isUnauthorized());
        mockMvc.perform(get("/api/historia-clinica/accesos").with(authentication(sesion(MEDICO, "MEDICO"))))
                .andExpect(status().isForbidden());
        mockMvc.perform(get("/api/historia-clinica/accesos").with(authentication(sesion(PACIENTE, "PACIENTE"))))
                .andExpect(status().isForbidden());
        mockMvc.perform(get("/api/historia-clinica/mia/accesos").with(authentication(sesion(MEDICO, "MEDICO"))))
                .andExpect(status().isForbidden());
        mockMvc.perform(get("/api/historia-clinica/mia/accesos").with(authentication(sesion(ADMIN, "ADMINISTRADOR"))))
                .andExpect(status().isForbidden());

        verifyNoInteractions(registroAccesos);
    }

    private static AccesoHistoriaClinicaDTO acceso(boolean permitido) {
        return new AccesoHistoriaClinicaDTO(1L, OffsetDateTime.of(2026, 12, 4, 10, 0, 0, 0, ZoneOffset.ofHours(-3)),
                9L, "Marta Suárez", Perfil.MEDICO, 42L, "Ana Pérez", "10000004",
                RecursoHistoriaClinica.HISTORIA, null, permitido);
    }

    private static Page<AccesoHistoriaClinicaDTO> pagina(AccesoHistoriaClinicaDTO acceso) {
        return new PageImpl<>(List.of(acceso), PageRequest.of(0, 20), 1);
    }

    private static Authentication sesion(SesionDTO sesion, String rol) {
        return UsernamePasswordAuthenticationToken.authenticated(
                sesion, null, List.of(new SimpleGrantedAuthority("ROLE_" + rol)));
    }
}
