package com.grupo2_sem2_2026.medisync.controller;

import com.grupo2_sem2_2026.medisync.config.WebSecurityConfig;
import com.grupo2_sem2_2026.medisync.dto.ConsultaDTO;
import com.grupo2_sem2_2026.medisync.dto.EspecialidadDTO;
import com.grupo2_sem2_2026.medisync.dto.PaseDTO;
import com.grupo2_sem2_2026.medisync.dto.PasePacienteDTO;
import com.grupo2_sem2_2026.medisync.dto.SesionDTO;
import com.grupo2_sem2_2026.medisync.exception.ConsultaInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.ConsultaYaRealizadaException;
import com.grupo2_sem2_2026.medisync.exception.DatosInvalidosException;
import com.grupo2_sem2_2026.medisync.exception.PacienteInexistenteException;
import com.grupo2_sem2_2026.medisync.exception.ReservaNoPermitidaException;
import com.grupo2_sem2_2026.medisync.exception.VigenciaPaseInvalidaException;
import com.grupo2_sem2_2026.medisync.model.EstadoPase;
import com.grupo2_sem2_2026.medisync.model.Perfil;
import com.grupo2_sem2_2026.medisync.service.AuthService;
import com.grupo2_sem2_2026.medisync.service.HistoriaClinicaService;
import com.grupo2_sem2_2026.medisync.service.RegistroAccesosHistoriaClinicaService;
import com.grupo2_sem2_2026.medisync.service.ReservaService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

import java.time.LocalDate;
import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Contrato HTTP de CU 5.1 (POST /api/consultas) y CU 5.2 (POST /api/pases). */
@WebMvcTest({HistoriaClinicaController.class, PaseController.class})
@Import(WebSecurityConfig.class)
class ConsultaPaseControllerTest {

    private static final String CONSULTA_JSON = """
            {"cedulaPaciente":"12345678","idReserva":70,"motivoConsulta":"Dolor","diagnostico":"Migraña",
             "tratamientoIndicado":"Reposo","instruccionesSeguimiento":"Control en 15 días"}""";
    private static final String PASE_JSON = """
            {"cedulaPaciente":"12345678","especialidadId":3,"mesesVigencia":2}""";

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private HistoriaClinicaService historiaClinicaService;
    @MockitoBean
    private RegistroAccesosHistoriaClinicaService registroAccesos;
    @MockitoBean
    private ReservaService reservaService;
    // dependencias de la cadena real de seguridad
    @MockitoBean
    private JwtDecoder supabaseJwtDecoder;
    @MockitoBean
    private AuthService authService;

    @Test
    void registrarConsultaResponde201ConElDtoYDelegaConLaSesion() throws Exception {
        when(historiaClinicaService.registrarConsulta(any(), any())).thenReturn(new ConsultaDTO(
                500L, 42L, 9L, 3L, LocalDate.of(2026, 10, 22), "Dolor", "Migraña", "Reposo",
                "Control en 15 días", null, true));

        mockMvc.perform(consulta(Perfil.MEDICO, CONSULTA_JSON))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.id").value(500))
                .andExpect(jsonPath("$.realizada").value(true));

        verify(historiaClinicaService).registrarConsulta(any(SesionDTO.class), any());
    }

    @Test
    void otorgarPaseResponde201ConElDto() throws Exception {
        when(reservaService.otorgarPase(any(), any()))
                .thenReturn(new PaseDTO(88L, 42L, 3L, LocalDate.of(2026, 12, 31), EstadoPase.HABILITADO));

        mockMvc.perform(pase(Perfil.MEDICO, PASE_JSON))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.id").value(88))
                .andExpect(jsonPath("$.estado").value("HABILITADO"))
                .andExpect(jsonPath("$.fechaVencimiento").value("2026-12-31"));
    }

    @Test
    void elPacienteListaSusPasesConVigenciaYEspecialidad() throws Exception {
        when(reservaService.listarPasesDelPaciente(any())).thenReturn(List.of(new PasePacienteDTO(
                88L, new EspecialidadDTO(3L, "Cardiología", null, true), LocalDate.of(2026, 12, 31),
                EstadoPase.HABILITADO, true, "Ana Pérez")));

        mockMvc.perform(get("/api/pases").with(authentication(autenticacion(Perfil.PACIENTE))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].id").value(88))
                .andExpect(jsonPath("$[0].especialidad.nombre").value("Cardiología"))
                .andExpect(jsonPath("$[0].fechaVencimiento").value("2026-12-31"))
                .andExpect(jsonPath("$[0].estado").value("HABILITADO"))
                .andExpect(jsonPath("$[0].vigente").value(true))
                .andExpect(jsonPath("$[0].medico").value("Ana Pérez"));

        verify(reservaService).listarPasesDelPaciente(any(SesionDTO.class));
    }

    @Test
    void listarPasesEsSoloDelPaciente() throws Exception {
        mockMvc.perform(get("/api/pases").with(authentication(autenticacion(Perfil.MEDICO))))
                .andExpect(status().isForbidden());
        mockMvc.perform(get("/api/pases")).andExpect(status().isUnauthorized());
        verifyNoInteractions(reservaService);
    }

    @Test
    void sinTokenResponde401() throws Exception {
        mockMvc.perform(post("/api/consultas").contentType(MediaType.APPLICATION_JSON).content(CONSULTA_JSON))
                .andExpect(status().isUnauthorized());
        mockMvc.perform(post("/api/pases").contentType(MediaType.APPLICATION_JSON).content(PASE_JSON))
                .andExpect(status().isUnauthorized());
        verifyNoInteractions(historiaClinicaService, reservaService);
    }

    @Test
    void unPacienteNoPuedeUsarNingunEndpointYResponde403() throws Exception {
        mockMvc.perform(consulta(Perfil.PACIENTE, CONSULTA_JSON)).andExpect(status().isForbidden());
        mockMvc.perform(pase(Perfil.PACIENTE, PASE_JSON)).andExpect(status().isForbidden());
        verifyNoInteractions(historiaClinicaService, reservaService);
    }

    @Test
    void erroresDeNegocioDeLaConsultaSeTraducenAlCodigoCorrecto() throws Exception {
        when(historiaClinicaService.registrarConsulta(any(), any()))
                .thenThrow(new DatosInvalidosException("faltan datos"))
                .thenThrow(new PacienteInexistenteException("sin paciente"))
                .thenThrow(new ConsultaYaRealizadaException("duplicada"))
                .thenThrow(new ReservaNoPermitidaException("sin emitir"));

        mockMvc.perform(consulta(Perfil.MEDICO, CONSULTA_JSON)).andExpect(status().isBadRequest());
        mockMvc.perform(consulta(Perfil.MEDICO, CONSULTA_JSON)).andExpect(status().isNotFound());
        mockMvc.perform(consulta(Perfil.MEDICO, CONSULTA_JSON)).andExpect(status().isConflict());
        mockMvc.perform(consulta(Perfil.MEDICO, CONSULTA_JSON)).andExpect(status().isConflict());
    }

    @Test
    void erroresDeNegocioDelPaseSeTraducenAlCodigoCorrecto() throws Exception {
        when(reservaService.otorgarPase(any(), any()))
                .thenThrow(new VigenciaPaseInvalidaException("más de 365 días"))
                .thenThrow(new PacienteInexistenteException("sin paciente"))
                .thenThrow(new ConsultaInexistenteException("sin consulta"));

        mockMvc.perform(pase(Perfil.MEDICO, PASE_JSON)).andExpect(status().isBadRequest());
        mockMvc.perform(pase(Perfil.MEDICO, PASE_JSON)).andExpect(status().isNotFound());
        mockMvc.perform(pase(Perfil.MEDICO, PASE_JSON))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.detail").value("sin consulta"));
    }

    @Test
    void jsonMalformadoResponde400SinLlamarAlServicio() throws Exception {
        mockMvc.perform(consulta(Perfil.MEDICO, "{x")).andExpect(status().isBadRequest());
        mockMvc.perform(pase(Perfil.MEDICO, "{x")).andExpect(status().isBadRequest());
        verifyNoInteractions(historiaClinicaService, reservaService);
    }

    private static MockHttpServletRequestBuilder consulta(Perfil perfil, String body) {
        return post("/api/consultas").with(authentication(autenticacion(perfil)))
                .contentType(MediaType.APPLICATION_JSON).content(body);
    }

    private static MockHttpServletRequestBuilder pase(Perfil perfil, String body) {
        return post("/api/pases").with(authentication(autenticacion(perfil)))
                .contentType(MediaType.APPLICATION_JSON).content(body);
    }

    private static Authentication autenticacion(Perfil perfil) {
        SesionDTO sesion = new SesionDTO("jwt", null, "9", "u@institucion.uy", "Usuario", perfil);
        return UsernamePasswordAuthenticationToken.authenticated(
                sesion, null, List.of(new SimpleGrantedAuthority("ROLE_" + perfil.name())));
    }
}
