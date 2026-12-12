package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.dto.AgregarPasesRequest;
import com.grupo2_sem2_2026.medisync.dto.AntecedentesPacienteDTO;
import com.grupo2_sem2_2026.medisync.dto.ConsultaRealizadaDTO;
import com.grupo2_sem2_2026.medisync.dto.ConsultaResumenDTO;
import com.grupo2_sem2_2026.medisync.dto.EspecialidadDTO;
import com.grupo2_sem2_2026.medisync.dto.FiltroHistoriaClinica;
import com.grupo2_sem2_2026.medisync.dto.PaseDeConsultaDTO;
import com.grupo2_sem2_2026.medisync.dto.PaseSolicitadoRequest;
import com.grupo2_sem2_2026.medisync.dto.ReservaParaConsultaDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.model.EstadoPase;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import org.springframework.http.MediaType;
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
import org.springframework.data.domain.Sort;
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
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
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
    private RegistroAccesosHistoriaClinicaService registroAccesos;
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
                .thenThrow(new AccessDeniedException("Solo puedes consultar la historia clínica de tus pacientes."));

        mockMvc.perform(get("/api/historia-clinica/pacientes/42").with(authentication(sesion(MEDICO, "MEDICO"))))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.detail").value("Solo puedes consultar la historia clínica de tus pacientes."));
    }

    @Test
    void sinTokenResponde401YOtroPerfilResponde403() throws Exception {
        mockMvc.perform(get("/api/historia-clinica/pacientes/42")).andExpect(status().isUnauthorized());
        mockMvc.perform(get("/api/historia-clinica/pacientes/42").with(authentication(sesion(PACIENTE, "PACIENTE"))))
                .andExpect(status().isForbidden());

        verifyNoInteractions(historiaClinicaService);
    }

    @Test
    void elMedicoVeLasEnfermedadesYAlergiasDelPaciente() throws Exception {
        when(historiaClinicaService.obtenerAntecedentes(any(), eq(42L))).thenReturn(
                new AntecedentesPacienteDTO(List.of("Asma"), List.of("Penicilina", "Polen")));

        mockMvc.perform(get("/api/historia-clinica/pacientes/42/antecedentes")
                        .with(authentication(sesion(MEDICO, "MEDICO"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.enfermedades[0]").value("Asma"))
                .andExpect(jsonPath("$.alergias[1]").value("Polen"));

        verify(historiaClinicaService).obtenerAntecedentes(eq(MEDICO), eq(42L));
    }

    @Test
    void lasEnfermedadesYAlergiasSonSoloParaElMedico() throws Exception {
        mockMvc.perform(get("/api/historia-clinica/pacientes/42/antecedentes"))
                .andExpect(status().isUnauthorized());
        mockMvc.perform(get("/api/historia-clinica/pacientes/42/antecedentes")
                        .with(authentication(sesion(PACIENTE, "PACIENTE"))))
                .andExpect(status().isForbidden());

        verifyNoInteractions(historiaClinicaService);
    }

    @Test
    void elMedicoListaLasReservasParaCrearConsulta() throws Exception {
        when(historiaClinicaService.listarReservasParaConsulta(any())).thenReturn(List.of(
                new ReservaParaConsultaDTO(73L, 11L, LocalDate.of(2026, 11, 2), LocalTime.of(9, 30), 4, 42L,
                        "Ana Pérez", "12345678", 5L, "Cardiología", "Consultorio 3", null)));

        mockMvc.perform(get("/api/consultas/pendientes").with(authentication(sesion(MEDICO, "MEDICO"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].reservaId").value(73))
                .andExpect(jsonPath("$[0].turnoId").value(11))
                .andExpect(jsonPath("$[0].fecha").value("2026-11-02"))
                .andExpect(jsonPath("$[0].hora").value("09:30:00"))
                .andExpect(jsonPath("$[0].nombrePaciente").value("Ana Pérez"))
                .andExpect(jsonPath("$[0].cedulaPaciente").value("12345678"))
                .andExpect(jsonPath("$[0].especialidadId").value(5));

        verify(historiaClinicaService).listarReservasParaConsulta(eq(MEDICO));
    }

    @Test
    void elMedicoListaSusConsultasRealizadasConLosFiltros() throws Exception {
        when(historiaClinicaService.listarConsultasRealizadas(any(), any(), any(), any())).thenReturn(new PageImpl<>(
                List.of(new ConsultaRealizadaDTO(5L, 73L, LocalDate.of(2026, 11, 2), LocalTime.of(9, 30), 42L,
                        "Ana Pérez", "12345678", 3L, "Cardiología", null, "Dolor", "Angina", "Reposo",
                        "Control", null, 2, true)),
                PageRequest.of(1, 10), 11));

        mockMvc.perform(get("/api/consultas/realizadas")
                        .param("paciente", "ana")
                        .param("fecha", "2026-11-02")
                        .param("pagina", "1")
                        .param("tamano", "10")
                        .with(authentication(sesion(MEDICO, "MEDICO"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.contenido[0].consultaId").value(5))
                .andExpect(jsonPath("$.contenido[0].diagnostico").value("Angina"))
                .andExpect(jsonPath("$.contenido[0].cantidadPases").value(2))
                .andExpect(jsonPath("$.totalElementos").value(11));

        verify(historiaClinicaService).listarConsultasRealizadas(
                eq(MEDICO), eq("ana"), eq(LocalDate.of(2026, 11, 2)), eq(PageRequest.of(1, 10)));
    }

    @Test
    void elMedicoOrdenaSusConsultasRealizadasPorPacienteOPorFecha() throws Exception {
        when(historiaClinicaService.listarConsultasRealizadas(any(), any(), any(), any()))
                .thenReturn(new PageImpl<>(List.of(), PageRequest.of(0, 20), 0));
        Sort recientesPrimero = Sort.by(Sort.Direction.DESC, "reserva.fecha", "reserva.hora", "id");

        mockMvc.perform(get("/api/consultas/realizadas")
                        .param("orden", "paciente,desc")
                        .with(authentication(sesion(MEDICO, "MEDICO"))))
                .andExpect(status().isOk());
        mockMvc.perform(get("/api/consultas/realizadas")
                        .param("orden", "fecha")
                        .with(authentication(sesion(MEDICO, "MEDICO"))))
                .andExpect(status().isOk());

        ArgumentCaptor<Pageable> paginas = ArgumentCaptor.forClass(Pageable.class);
        verify(historiaClinicaService, times(2)).listarConsultasRealizadas(
                eq(MEDICO), eq(null), eq(null), paginas.capture());
        assertEquals(Sort.by(Sort.Direction.DESC, "reserva.paciente.nombre", "reserva.paciente.apellido")
                .and(recientesPrimero), paginas.getAllValues().get(0).getSort());
        assertEquals(Sort.by(Sort.Direction.ASC, "reserva.fecha", "reserva.hora", "id"),
                paginas.getAllValues().get(1).getSort());
    }

    @Test
    void unOrdenDeConsultasRealizadasNoPermitidoDa400() throws Exception {
        for (String orden : List.of("diagnostico", "fecha,arriba", "fecha,asc,id")) {
            mockMvc.perform(get("/api/consultas/realizadas")
                            .param("orden", orden)
                            .with(authentication(sesion(MEDICO, "MEDICO"))))
                    .andExpect(status().isBadRequest());
        }
        verifyNoInteractions(historiaClinicaService);
    }

    @Test
    void elMedicoVeYAgregaPasesAUnaConsulta() throws Exception {
        PaseDeConsultaDTO pase = new PaseDeConsultaDTO(8L,
                new EspecialidadDTO(4L, "Neurología", null, true), LocalDate.of(2026, 12, 1),
                EstadoPase.HABILITADO, PaseDeConsultaDTO.Tipo.DERIVACION);
        when(historiaClinicaService.listarPasesDeConsulta(any(), eq(5L))).thenReturn(List.of(pase));
        when(historiaClinicaService.agregarPases(any(), eq(5L), any())).thenReturn(List.of(pase));

        mockMvc.perform(get("/api/consultas/5/pases").with(authentication(sesion(MEDICO, "MEDICO"))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].especialidad.nombre").value("Neurología"))
                .andExpect(jsonPath("$[0].tipo").value("DERIVACION"));

        mockMvc.perform(post("/api/consultas/5/pases")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"pases\":[{\"especialidadId\":4,\"mesesVigencia\":1}]}")
                        .with(authentication(sesion(MEDICO, "MEDICO"))))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$[0].id").value(8));

        ArgumentCaptor<AgregarPasesRequest> pedido = ArgumentCaptor.forClass(AgregarPasesRequest.class);
        verify(historiaClinicaService).agregarPases(eq(MEDICO), eq(5L), pedido.capture());
        assertEquals(List.of(new PaseSolicitadoRequest(4L, 1)), pedido.getValue().pases());
    }

    @Test
    void lasConsultasRealizadasYSusPasesSonSoloDelMedico() throws Exception {
        // la regla de /consultas/* admite PACIENTE: las específicas tienen que ganarle
        mockMvc.perform(get("/api/consultas/realizadas").with(authentication(sesion(PACIENTE, "PACIENTE"))))
                .andExpect(status().isForbidden());
        mockMvc.perform(get("/api/consultas/5/pases").with(authentication(sesion(PACIENTE, "PACIENTE"))))
                .andExpect(status().isForbidden());
        mockMvc.perform(post("/api/consultas/5/pases")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"pases\":[]}")
                        .with(authentication(sesion(PACIENTE, "PACIENTE"))))
                .andExpect(status().isForbidden());
        mockMvc.perform(get("/api/consultas/realizadas")).andExpect(status().isUnauthorized());

        verifyNoInteractions(historiaClinicaService);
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
